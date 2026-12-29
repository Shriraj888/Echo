#include "speech_follower.h"

#include <mmreg.h>
#include <objbase.h>
#include <sapi.h>

#include <algorithm>
#include <condition_variable>
#include <cstring>
#include <deque>
#include <vector>

namespace {

// Minimal RAII helper for COM pointers without pulling in ATL/sphelper warnings.
template <typename T>
class ComPtr {
 public:
  ComPtr() = default;
  ~ComPtr() { Reset(); }
  ComPtr(const ComPtr&) = delete;
  ComPtr& operator=(const ComPtr&) = delete;

  T* Get() const { return ptr_; }
  T** Put() {
    Reset();
    return &ptr_;
  }
  T* operator->() const { return ptr_; }
  explicit operator bool() const { return ptr_ != nullptr; }

  void Reset() {
    if (ptr_) {
      ptr_->Release();
      ptr_ = nullptr;
    }
  }

 private:
  T* ptr_ = nullptr;
};

// SAPI wave format GUID equivalent to SPDFID_WaveFormatEx.
const GUID kSpdfidWaveFormatEx = {
    0xc31adbae,
    0x527f,
    0x4ff5,
    {0xa2, 0x30, 0xf6, 0x2b, 0xb6, 0x1f, 0xf7, 0x0c},
};

}  // namespace

// Thread-safe blocking ISpStreamFormat implementation fed by AudioRecorder's
// in-memory 16 kHz mono 16-bit PCM buffers. Zero bytes touch disk.
class SpeechFollower::PcmInputStream : public ISpStreamFormat {
 public:
  PcmInputStream() {
    wfx_.wFormatTag = WAVE_FORMAT_PCM;
    wfx_.nChannels = 1;
    wfx_.nSamplesPerSec = 16000;
    wfx_.wBitsPerSample = 16;
    wfx_.nBlockAlign = 2;
    wfx_.nAvgBytesPerSec = 32000;
    wfx_.cbSize = 0;
  }

  void Push(const uint8_t* data, size_t size) {
    if (!data || size == 0) return;
    {
      std::lock_guard<std::mutex> lock(mu_);
      if (closed_) return;
      // Keep bounded (~2 seconds max latency) so stalled reads never grow heap.
      constexpr size_t kMaxQueuedBytes = 64000;
      if (queue_.size() + size > kMaxQueuedBytes) {
        const size_t drop = (queue_.size() + size) - kMaxQueuedBytes;
        // Keep drops 2-byte aligned so 16-bit mono PCM samples stay aligned.
        const size_t aligned_drop = (drop + 1) & ~size_t{1};
        const size_t actual_drop = std::min(aligned_drop, queue_.size() & ~size_t{1});
        queue_.erase(queue_.begin(),
                     queue_.begin() + static_cast<ptrdiff_t>(actual_drop));
      }
      queue_.insert(queue_.end(), data, data + size);
    }
    cv_.notify_one();
  }

  void Close() {
    {
      std::lock_guard<std::mutex> lock(mu_);
      closed_ = true;
      for (auto& b : queue_) b = 0;
      queue_.clear();
    }
    cv_.notify_all();
  }

  // IUnknown
  STDMETHODIMP QueryInterface(REFIID riid, void** ppv) override {
    if (!ppv) return E_POINTER;
    if (riid == __uuidof(IUnknown) || riid == __uuidof(ISequentialStream) ||
        riid == __uuidof(IStream) || riid == __uuidof(ISpStreamFormat)) {
      *ppv = static_cast<ISpStreamFormat*>(this);
      AddRef();
      return S_OK;
    }
    *ppv = nullptr;
    return E_NOINTERFACE;
  }

  STDMETHODIMP_(ULONG) AddRef() override {
    return static_cast<ULONG>(InterlockedIncrement(&refs_));
  }

  STDMETHODIMP_(ULONG) Release() override {
    const LONG remaining = InterlockedDecrement(&refs_);
    if (remaining == 0) {
      delete this;
    }
    return static_cast<ULONG>(remaining);
  }

  // ISequentialStream
  STDMETHODIMP Read(void* pv, ULONG cb, ULONG* pcbRead) override {
    if (!pv) return E_POINTER;
    if (pcbRead) *pcbRead = 0;
    if (cb == 0) return S_OK;

    std::unique_lock<std::mutex> lock(mu_);
    cv_.wait(lock, [this]() { return !queue_.empty() || closed_; });
    if (queue_.empty() && closed_) {
      return S_FALSE;
    }

    const size_t to_read = std::min<size_t>(cb, queue_.size());
    uint8_t* dst = static_cast<uint8_t*>(pv);
    for (size_t i = 0; i < to_read; ++i) {
      dst[i] = queue_.front();
      queue_.pop_front();
    }
    bytes_read_ += to_read;
    if (pcbRead) *pcbRead = static_cast<ULONG>(to_read);
    // Partial read while still open is NOT EOF; only signal S_FALSE once closed and drained.
    return S_OK;
  }

  STDMETHODIMP Write(const void*, ULONG, ULONG*) override {
    return STG_E_ACCESSDENIED;
  }

  // IStream
  STDMETHODIMP Seek(LARGE_INTEGER dlibMove, DWORD dwOrigin,
                    ULARGE_INTEGER* plibNewPosition) override {
    if (dwOrigin != STREAM_SEEK_CUR || dlibMove.QuadPart != 0) {
      return STG_E_INVALIDFUNCTION;
    }
    std::lock_guard<std::mutex> lock(mu_);
    if (plibNewPosition) {
      plibNewPosition->QuadPart = bytes_read_;
    }
    return S_OK;
  }

  STDMETHODIMP SetSize(ULARGE_INTEGER) override { return E_NOTIMPL; }
  STDMETHODIMP CopyTo(IStream*, ULARGE_INTEGER, ULARGE_INTEGER*,
                      ULARGE_INTEGER*) override {
    return E_NOTIMPL;
  }
  STDMETHODIMP Commit(DWORD) override { return S_OK; }
  STDMETHODIMP Revert() override { return E_NOTIMPL; }
  STDMETHODIMP LockRegion(ULARGE_INTEGER, ULARGE_INTEGER, DWORD) override {
    return E_NOTIMPL;
  }
  STDMETHODIMP UnlockRegion(ULARGE_INTEGER, ULARGE_INTEGER, DWORD) override {
    return E_NOTIMPL;
  }
  STDMETHODIMP Stat(STATSTG* pstatstg, DWORD) override {
    if (!pstatstg) return E_POINTER;
    std::memset(pstatstg, 0, sizeof(STATSTG));
    pstatstg->type = STGTY_STREAM;
    pstatstg->cbSize.QuadPart = 0;
    return S_OK;
  }
  STDMETHODIMP Clone(IStream**) override { return E_NOTIMPL; }

  // ISpStreamFormat
  STDMETHODIMP GetFormat(GUID* pguidFormatId,
                         WAVEFORMATEX** ppCoMemWaveFormatEx) override {
    if (!pguidFormatId || !ppCoMemWaveFormatEx) return E_POINTER;
    *pguidFormatId = kSpdfidWaveFormatEx;
    auto* copy = static_cast<WAVEFORMATEX*>(CoTaskMemAlloc(sizeof(WAVEFORMATEX)));
    if (!copy) return E_OUTOFMEMORY;
    std::memcpy(copy, &wfx_, sizeof(WAVEFORMATEX));
    *ppCoMemWaveFormatEx = copy;
    return S_OK;
  }

 private:
  ~PcmInputStream() = default;

  LONG refs_ = 1;
  WAVEFORMATEX wfx_{};
  std::mutex mu_;
  std::condition_variable cv_;
  std::deque<uint8_t> queue_;
  uint64_t bytes_read_ = 0;
  bool closed_ = false;
};

SpeechFollower::SpeechFollower() = default;

SpeechFollower::~SpeechFollower() {
  Stop();
}

const wchar_t* SpeechFollower::PickLanguageAttr(const std::string& code) {
  if (code == "hi-IN" || code == "hinglish") return L"Language=439";
  if (code == "bn-IN") return L"Language=445";
  if (code == "gu-IN") return L"Language=447";
  if (code == "kn-IN") return L"Language=44b";
  if (code == "ml-IN") return L"Language=44c";
  if (code == "mr-IN") return L"Language=44e";
  if (code == "od-IN") return L"Language=448";
  if (code == "pa-IN") return L"Language=446";
  if (code == "ta-IN") return L"Language=449";
  if (code == "te-IN") return L"Language=44a";
  if (code == "en-IN") return L"Language=4009";
  if (code.empty() || code.rfind("en", 0) == 0) return L"Language=409";
  return nullptr;
}

std::string SpeechFollower::WideToUtf8(const wchar_t* wide) {
  if (!wide || wide[0] == L'\0') return {};
  const int needed = WideCharToMultiByte(CP_UTF8, 0, wide, -1, nullptr, 0,
                                         nullptr, nullptr);
  if (needed <= 1) return {};
  std::string out(static_cast<size_t>(needed - 1), '\0');
  WideCharToMultiByte(CP_UTF8, 0, wide, -1, out.data(), needed, nullptr,
                      nullptr);
  return out;
}

bool SpeechFollower::Start(const std::string& language_code) {
  Stop();

  HANDLE stop_ev = CreateEventW(nullptr, TRUE, FALSE, nullptr);
  HANDLE ready_ev = CreateEventW(nullptr, TRUE, FALSE, nullptr);
  if (!stop_ev || !ready_ev) {
    if (stop_ev) CloseHandle(stop_ev);
    if (ready_ev) CloseHandle(ready_ev);
    return false;
  }

  auto* pcm_stream = new PcmInputStream();

  {
    std::lock_guard<std::mutex> lock(mutex_);
    stop_event_ = stop_ev;
    ready_event_ = ready_ev;
    stream_ = pcm_stream;
    final_seq_ = 0;
    final_text_.clear();
    interim_text_.clear();
    error_.clear();
    started_ok_.store(false);
    active_.store(true);
  }

  worker_ = std::thread(&SpeechFollower::WorkerLoop, this, language_code,
                        stop_ev);
  // Wait briefly for recognizer initialization so caller knows immediately
  // whether live word verification is active for this language.
  WaitForSingleObject(ready_ev, 2500);
  if (!started_ok_.load()) {
    Stop();
    return false;
  }
  return true;
}

void SpeechFollower::Stop() {
  HANDLE stop_ev = nullptr;
  PcmInputStream* stream_to_close = nullptr;
  std::thread worker_to_join;

  {
    std::lock_guard<std::mutex> lock(mutex_);
    active_.store(false);
    stop_ev = stop_event_;
    stream_to_close = stream_;
    stream_ = nullptr;
    if (worker_.joinable()) {
      worker_to_join = std::move(worker_);
    }
  }

  if (stop_ev) SetEvent(stop_ev);
  if (stream_to_close) {
    stream_to_close->Close();
  }
  if (worker_to_join.joinable()) {
    worker_to_join.join();
  }

  {
    std::lock_guard<std::mutex> lock(mutex_);
    if (stream_to_close) stream_to_close->Release();
    if (stop_event_) {
      CloseHandle(stop_event_);
      stop_event_ = nullptr;
    }
    if (ready_event_) {
      CloseHandle(ready_event_);
      ready_event_ = nullptr;
    }
    interim_text_.clear();
  }
}

void SpeechFollower::PushPcm(const uint8_t* data, size_t size) {
  if (!active_.load() || !data || size == 0) return;
  PcmInputStream* s = nullptr;
  {
    std::lock_guard<std::mutex> lock(mutex_);
    if (stream_) {
      s = stream_;
      s->AddRef();
    }
  }
  if (s) {
    s->Push(data, size);
    s->Release();
  }
}

SpeechFollower::Snapshot SpeechFollower::Poll() {
  std::lock_guard<std::mutex> lock(mutex_);
  Snapshot snap;
  snap.active = active_.load();
  snap.final_seq = final_seq_;
  snap.final_text = final_text_;
  snap.interim_text = interim_text_;
  snap.error = error_;
  return snap;
}

void SpeechFollower::WorkerLoop(std::string language_code, HANDLE stop_event) {
  struct CoUninitGuard {
    bool active;
    ~CoUninitGuard() {
      if (active) CoUninitialize();
    }
  };
  const HRESULT com_hr = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  // Must stay declared before all ComPtrs so Release() runs before CoUninitialize().
  const CoUninitGuard co_uninit{SUCCEEDED(com_hr)};
  (void)co_uninit;

  auto signal_ready = [this](bool ok, const char* err_msg) {
    {
      std::lock_guard<std::mutex> lock(mutex_);
      if (err_msg) error_ = err_msg;
      started_ok_.store(ok);
      if (ready_event_) SetEvent(ready_event_);
    }
  };

  // Match requested language strictly (for English, prefer installed en-US).
  const wchar_t* req_attr = PickLanguageAttr(language_code);
  const bool is_english =
      language_code.rfind("en", 0) == 0 || language_code.empty();
  if (!req_attr) {
    signal_ready(false, "No matching Windows speech recognizer installed.");
    active_.store(false);
    return;
  }

  ComPtr<ISpObjectTokenCategory> category;
  HRESULT hr = CoCreateInstance(CLSID_SpObjectTokenCategory, nullptr,
                                CLSCTX_ALL, IID_ISpObjectTokenCategory,
                                reinterpret_cast<void**>(category.Put()));
  if (FAILED(hr) || !category) {
    signal_ready(false, "Speech token category unavailable.");
    return;
  }

  hr = category->SetId(SPCAT_RECOGNIZERS, FALSE);
  if (FAILED(hr)) {
    signal_ready(false, "Speech recognizers category unavailable.");
    return;
  }

  ComPtr<IEnumSpObjectTokens> tokens;
  hr = category->EnumTokens(req_attr, nullptr, tokens.Put());
  ComPtr<ISpObjectToken> rec_token;
  if (SUCCEEDED(hr) && tokens) {
    ULONG fetched = 0;
    tokens->Next(1, rec_token.Put(), &fetched);
  }
  // For en-IN try en-US fallback if en-IN isn't installed separately.
  if (!rec_token && is_english) {
    tokens.Reset();
    hr = category->EnumTokens(L"Language=409", nullptr, tokens.Put());
    if (SUCCEEDED(hr) && tokens) {
      ULONG fetched = 0;
      tokens->Next(1, rec_token.Put(), &fetched);
    }
  }
  if (!rec_token) {
    signal_ready(false, "No matching Windows speech recognizer installed.");
    active_.store(false);
    return;
  }

  ComPtr<ISpRecognizer> recognizer;
  hr = CoCreateInstance(CLSID_SpInprocRecognizer, nullptr, CLSCTX_ALL,
                        IID_ISpRecognizer,
                        reinterpret_cast<void**>(recognizer.Put()));
  if (FAILED(hr) || !recognizer) {
    signal_ready(false, "Could not create in-process recognizer.");
    active_.store(false);
    return;
  }

  hr = recognizer->SetRecognizer(rec_token.Get());
  if (FAILED(hr)) {
    signal_ready(false, "Could not select recognizer.");
    active_.store(false);
    return;
  }

  PcmInputStream* input = nullptr;
  {
    std::lock_guard<std::mutex> lock(mutex_);
    if (stream_) {
      input = stream_;
      input->AddRef();
    }
  }
  if (!input) {
    signal_ready(false, "Audio input stream missing.");
    active_.store(false);
    return;
  }

  hr = recognizer->SetInput(input, TRUE);
  input->Release();
  if (FAILED(hr)) {
    signal_ready(false, "Could not bind live PCM stream to recognizer.");
    active_.store(false);
    return;
  }

  ComPtr<ISpRecoContext> context;
  hr = recognizer->CreateRecoContext(context.Put());
  if (FAILED(hr) || !context) {
    signal_ready(false, "Could not create recognition context.");
    active_.store(false);
    return;
  }

  hr = context->SetNotifyWin32Event();
  HANDLE notify_event = context->GetNotifyEventHandle();
  if (FAILED(hr) || !notify_event || notify_event == INVALID_HANDLE_VALUE) {
    signal_ready(false, "Could not create recognizer event handle.");
    active_.store(false);
    return;
  }

  const ULONGLONG interest =
      SPFEI(SPEI_HYPOTHESIS) | SPFEI(SPEI_RECOGNITION);
  hr = context->SetInterest(interest, interest);
  if (FAILED(hr)) {
    signal_ready(false, "Could not subscribe to recognizer events.");
    active_.store(false);
    return;
  }

  ComPtr<ISpRecoGrammar> grammar;
  hr = context->CreateGrammar(1, grammar.Put());
  if (FAILED(hr) || !grammar) {
    signal_ready(false, "Could not create dictation grammar.");
    active_.store(false);
    return;
  }

  hr = grammar->LoadDictation(nullptr, SPLO_STATIC);
  if (FAILED(hr)) {
    signal_ready(false, "Could not load dictation grammar.");
    active_.store(false);
    return;
  }

  hr = grammar->SetDictationState(SPRS_ACTIVE);
  if (FAILED(hr)) {
    signal_ready(false, "Could not activate dictation.");
    active_.store(false);
    return;
  }

  signal_ready(true, nullptr);

  HANDLE wait_handles[2] = {stop_event, notify_event};
  while (active_.load()) {
    const DWORD res = WaitForMultipleObjects(2, wait_handles, FALSE, 120);
    if (res == WAIT_OBJECT_0 || res == WAIT_FAILED || !active_.load()) break;

    SPEVENT event{};
    ULONG fetched = 0;
    while (active_.load() &&
           context->GetEvents(1, &event, &fetched) == S_OK && fetched == 1) {
      if ((event.eEventId == SPEI_HYPOTHESIS ||
           event.eEventId == SPEI_RECOGNITION) &&
          event.elParamType == SPET_LPARAM_IS_OBJECT && event.lParam != 0) {
        auto* reco_result = reinterpret_cast<ISpRecoResult*>(event.lParam);
        wchar_t* text = nullptr;
        if (SUCCEEDED(reco_result->GetText(static_cast<ULONG>(SP_GETWHOLEPHRASE),
                                           static_cast<ULONG>(SP_GETWHOLEPHRASE),
                                           TRUE, &text, nullptr)) &&
            text) {
          const std::string utf8 = WideToUtf8(text);
          CoTaskMemFree(text);
          std::lock_guard<std::mutex> lock(mutex_);
          if (event.eEventId == SPEI_RECOGNITION) {
            final_text_ = utf8;
            final_seq_++;
            interim_text_.clear();
          } else {
            interim_text_ = utf8;
          }
        }
        reco_result->Release();
      } else if (event.elParamType == SPET_LPARAM_IS_OBJECT &&
                 event.lParam != 0) {
        reinterpret_cast<IUnknown*>(event.lParam)->Release();
      } else if (event.elParamType == SPET_LPARAM_IS_TOKEN &&
                 event.lParam != 0) {
        reinterpret_cast<IUnknown*>(event.lParam)->Release();
      } else if (event.elParamType == SPET_LPARAM_IS_STRING &&
                 event.lParam != 0) {
        CoTaskMemFree(reinterpret_cast<void*>(event.lParam));
      }
      std::memset(&event, 0, sizeof(event));
    }
  }

  grammar->SetDictationState(SPRS_INACTIVE);
  active_.store(false);
}
