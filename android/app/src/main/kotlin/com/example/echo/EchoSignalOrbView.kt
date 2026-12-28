package com.example.echo

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RuntimeShader
import android.graphics.Shader
import android.os.Build
import android.util.TypedValue
import android.view.Choreographer
import android.view.View
import kotlin.math.exp
import kotlin.math.sin

/**
 * Native Android counterpart of Flutter's `EchoSignalOrb`
 * (`lib/presentation/widgets/signal_orb.dart` / `shaders/signal_orb.frag`).
 *
 * Uses Android 13+ (API 33) `RuntimeShader` (AGSL) to render the exact same
 * animated 3D swirling sphere inside the system overlay call window, with a
 * clean radial-gradient fallback for older Android versions.
 */
class EchoSignalOrbView(context: Context) : View(context) {
    private val ringOuterPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = dp(1f)
    }
    private val ringInnerFillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
        color = Color.parseColor("#0AD6EEFF")
    }
    private val ringInnerStrokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = dp(1.2f)
    }
    private val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
    }
    private val orbPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val fallbackPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val clipPath = Path()

    private var runtimeShader: Any? = null
    private var shaderFailed: Boolean = false

    // Mood targets (default: sky listening — matches Flutter's smooth phase).
    private var tintColor: Int = Color.parseColor("#158AE8")
    private var lightColor: Int = Color.parseColor("#C4EBFF")
    private var ringColor: Int = Color.parseColor("#84CAFC")

    private var targetVel: Float = 0.44f
    private var targetListen: Float = 1.0f
    private var targetThink: Float = 0.0f

    // Smoothed animation state.
    private var time: Float = 1.4f
    private var velocity: Float = 0.44f
    private var listen: Float = 1.0f
    private var think: Float = 0.0f
    private var energy: Float = 0.24f

    private var lastFrameNanos: Long = 0L
    private var animating: Boolean = false

    private val frameCallback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            if (!animating || !isAttachedToWindow) return
            val dt = if (lastFrameNanos == 0L) {
                0.016f
            } else {
                ((frameTimeNanos - lastFrameNanos) / 1e9).toFloat().coerceIn(0f, 0.05f)
            }
            lastFrameNanos = frameTimeNanos

            val k = (1.0 - exp((-dt * 7.5f).toDouble())).toFloat()
            velocity += (targetVel - velocity) * k
            listen += (targetListen - listen) * k
            think += (targetThink - think) * k

            val signal = listen * (0.24f + 0.15f * sin(time * 5f)) + think * 0.18f
            val targetEnergy = signal.coerceIn(0f, 1f)
            energy += (targetEnergy - energy) * (1.0 - exp((-dt * 16f).toDouble())).toFloat()
            time += dt * velocity

            invalidate()
            Choreographer.getInstance().postFrameCallback(this)
        }
    }

    init {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            initRuntimeShader()
        }
        setMood("ringing")
    }

    private fun initRuntimeShader() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        try {
            val shader = RuntimeShader(AGSL_SIGNAL_ORB)
            runtimeShader = shader
            orbPaint.shader = shader
        } catch (_: Throwable) {
            shaderFailed = true
            runtimeShader = null
            orbPaint.shader = null
        }
    }

    fun setMood(state: String) {
        when (state) {
            "grace" -> {
                tintColor = Color.parseColor("#2D8F8B")
                lightColor = Color.parseColor("#B2EBE4")
                ringColor = Color.parseColor("#8EDED6")
                targetVel = 0.44f
                targetListen = 1.0f
                targetThink = 0.0f
            }

            "closing" -> {
                tintColor = Color.parseColor("#C94A34")
                lightColor = Color.parseColor("#FFB8AA")
                ringColor = Color.parseColor("#FF8670")
                targetVel = 0.44f
                targetListen = 1.0f
                targetThink = 0.0f
            }

            "judging", "probing" -> {
                tintColor = Color.parseColor("#1C5E91")
                lightColor = Color.parseColor("#99CBE8")
                ringColor = Color.parseColor("#84CAFC")
                targetVel = 0.82f
                targetListen = 0.0f
                targetThink = 1.0f
            }

            else -> {
                // ringing / listening / idle
                tintColor = Color.parseColor("#158AE8")
                lightColor = Color.parseColor("#C4EBFF")
                ringColor = Color.parseColor("#84CAFC")
                targetVel = 0.44f
                targetListen = 1.0f
                targetThink = 0.0f
            }
        }
        invalidate()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        startAnimating()
    }

    override fun onDetachedFromWindow() {
        stopAnimating()
        super.onDetachedFromWindow()
    }

    override fun onVisibilityChanged(changedView: View, visibility: Int) {
        super.onVisibilityChanged(changedView, visibility)
        if (visibility == VISIBLE && isAttachedToWindow) {
            startAnimating()
        } else {
            stopAnimating()
        }
    }

    private fun startAnimating() {
        if (animating || visibility != VISIBLE) return
        animating = true
        lastFrameNanos = 0L
        Choreographer.getInstance().postFrameCallback(frameCallback)
    }

    private fun stopAnimating() {
        if (!animating) return
        animating = false
        Choreographer.getInstance().removeFrameCallback(frameCallback)
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val size = minOf(width, height).toFloat()
        if (size <= 2f) return
        val cx = width / 2f
        val cy = height / 2f

        // Soft listening halo matching Flutter's EchoSignalOrb glow.
        if (listen > 0.05f) {
            val glowRadius = size * 0.50f
            val alphaOuter = (0x66 * listen).toInt().coerceIn(0, 255)
            val tintWithAlpha = Color.argb(
                alphaOuter,
                Color.red(tintColor),
                Color.green(tintColor),
                Color.blue(tintColor),
            )
            val glowMid = Color.argb(
                (alphaOuter * 0.45f).toInt(),
                Color.red(lightColor),
                Color.green(lightColor),
                Color.blue(lightColor),
            )
            glowPaint.shader = RadialGradient(
                cx,
                cy,
                glowRadius,
                intArrayOf(glowMid, tintWithAlpha, Color.TRANSPARENT),
                floatArrayOf(0f, 0.58f, 1f),
                Shader.TileMode.CLAMP,
            )
            canvas.drawCircle(cx, cy, glowRadius, glowPaint)
        }

        // Outer & inner concentric frame rings matching EchoSignalOrb.
        val outerR = size * 0.49f
        ringOuterPaint.color = withAlpha(ringColor, 0.26f)
        canvas.drawCircle(cx, cy, outerR, ringOuterPaint)

        val innerR = size * 0.44f
        canvas.drawCircle(cx, cy, innerR, ringInnerFillPaint)
        ringInnerStrokePaint.color = withAlpha(ringColor, 0.52f)
        canvas.drawCircle(cx, cy, innerR, ringInnerStrokePaint)

        val orbDiameter = size * 0.78f
        val orbRadius = orbDiameter / 2f
        val orbLeft = cx - orbRadius
        val orbTop = cy - orbRadius

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            !shaderFailed &&
            canvas.isHardwareAccelerated &&
            runtimeShader is RuntimeShader
        ) {
            val saveCount = canvas.save()
            try {
                val shader = runtimeShader as RuntimeShader
                shader.setFloatUniform("uTime", time)
                shader.setFloatUniform("uResolution", orbDiameter, orbDiameter)
                shader.setFloatUniform(
                    "uTint",
                    Color.red(tintColor) / 255f,
                    Color.green(tintColor) / 255f,
                    Color.blue(tintColor) / 255f,
                )
                shader.setFloatUniform(
                    "uLight",
                    Color.red(lightColor) / 255f,
                    Color.green(lightColor) / 255f,
                    Color.blue(lightColor) / 255f,
                )
                shader.setFloatUniform("uMotion", energy, listen, think, 0f)
                shader.setFloatUniform("uIntensity", 1.0f)

                canvas.translate(orbLeft, orbTop)
                clipPath.reset()
                clipPath.addCircle(orbRadius, orbRadius, orbRadius, Path.Direction.CW)
                canvas.clipPath(clipPath)
                canvas.drawRect(0f, 0f, orbDiameter, orbDiameter, orbPaint)
                canvas.restoreToCount(saveCount)
            } catch (_: Throwable) {
                canvas.restoreToCount(saveCount)
                shaderFailed = true
                runtimeShader = null
                orbPaint.shader = null
                drawFallbackOrb(canvas, cx, cy, orbRadius, orbDiameter)
            }
        } else {
            drawFallbackOrb(canvas, cx, cy, orbRadius, orbDiameter)
        }
    }

    private fun drawFallbackOrb(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        orbRadius: Float,
        orbDiameter: Float,
    ) {
        val deepColor = Color.rgb(
            (Color.red(tintColor) * 0.16f).toInt(),
            (Color.green(tintColor) * 0.22f).toInt(),
            (Color.blue(tintColor) * 0.34f).toInt(),
        )
        fallbackPaint.shader = RadialGradient(
            cx - orbRadius * 0.34f,
            cy - orbRadius * 0.38f,
            orbDiameter * 0.92f,
            intArrayOf(lightColor, tintColor, deepColor),
            floatArrayOf(0f, 0.56f, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawCircle(cx, cy, orbRadius, fallbackPaint)
    }

    private fun withAlpha(color: Int, alpha: Float): Int {
        return Color.argb(
            (alpha * 255f).toInt().coerceIn(0, 255),
            Color.red(color),
            Color.green(color),
            Color.blue(color),
        )
    }

    private fun dp(value: Float): Float {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value,
            resources.displayMetrics,
        )
    }

    companion object {
        // 1:1 AGSL port of shaders/signal_orb.frag (extension-echo SignalOrb.tsx).
        private val AGSL_SIGNAL_ORB = """
            uniform float uTime;
            uniform float2 uResolution;
            uniform float3 uTint;
            uniform float3 uLight;
            uniform float4 uMotion;
            uniform float uIntensity;

            float grain(float2 p) {
                float3 q = fract(p.xyx * float3(0.1031, 0.103, 0.0973));
                q += dot(q, q.yzx + 33.33);
                return fract((q.x + q.y) * q.z);
            }

            float noise(float2 p) {
                float2 i = floor(p);
                float2 f = fract(p);
                f = f * f * (3.0 - 2.0 * f);
                return mix(
                    mix(grain(i), grain(i + float2(1.0, 0.0)), f.x),
                    mix(grain(i + float2(0.0, 1.0)), grain(i + float2(1.0, 1.0)), f.x),
                    f.y
                ) - 0.5;
            }

            float haze(float2 p) {
                float2x2 m = float2x2(1.69, 1.27, -1.27, 1.69);
                return noise(p)
                    + 0.48 * noise(m * p)
                    + 0.24 * noise(m * m * p)
                    + 0.12 * noise(m * m * m * p);
            }

            float speechRipple(float a, float t, float energy) {
                float roll = sin(2.0 * a + t * 3.1 + 0.6 * sin(2.4 * t));
                float swell = sin(3.0 * a - t * 3.9 + 1.2 * sin(1.9 * t));
                float ripple = sin(5.0 * a + t * 5.8 + roll) + 0.5 * sin(7.0 * a - t * 4.4 + swell);
                return (0.51 + 0.49 * energy) * (0.038 * roll + 0.045 * swell + 0.019 * ripple);
            }

            half4 main(float2 coord) {
                float2 res = max(uResolution, float2(1.0));
                float2 uv = (coord / res.x) * 2.0 - 1.0;
                uv.y = -uv.y;

                float t = uTime;
                float energy = uMotion.x;
                float listen = uMotion.y;
                float wave = uMotion.z;
                float speak = uMotion.w;

                float small = 1.0 - smoothstep(36.0, 124.0, res.y);
                float radius = 0.84 + 0.024 * listen + 0.006 * sin(t * 2.0) + energy * 0.076 - 0.018 * speak;
                float ripple = speechRipple(atan(uv.y, uv.x + 0.00001), t, energy);
                ripple *= speak * smoothstep(0.0, 0.68, length(uv));
                float peak = max(0.0, radius + ripple - 0.92);
                radius += ripple - peak * peak / (peak + 0.07);

                float2 p = uv / radius;
                float phase = (5.1 - small * 0.4) * p.x - 3.2 * t + 0.34 * sin(p.x * 2.4 + t * 1.6);
                float crest = sin(phase);
                float swell = 0.5 + 0.5 * sin(2.2 * t);
                p /= float2(1.0 + wave * 0.032, 1.0 - wave * 0.059);
                p.y -= wave * (0.03 + 0.019 * swell) * crest;

                float d = length(p) - 1.0;
                float aa = max(1.0 / res.x, 0.016);
                float coverage = 1.0 - smoothstep(-aa, aa, d);
                if (coverage <= 0.0) {
                    return half4(0.0);
                }

                float3 mist = mix(uLight, float3(0.92, 0.97, 1.0), 0.62);
                float3 deep = uTint * float3(0.14, 0.19, 0.30);
                float z = sqrt(max(0.0, 1.0 - dot(p, p)));
                float arc = 1.0 - z;
                float2 q = p;
                q *= 1.0 + 0.80 * arc;
                float angle = (0.18 + 0.24 * sin(0.82 * t) + (0.56 + speak * 0.32) * z) * (1.0 - 0.63 * wave);
                float ca = cos(angle);
                float sa = sin(angle);
                q = float2x2(ca, sa, -sa, ca) * q;
                float band = (0.23 + 0.094 * swell) * sin(phase + 2.1 * arc);
                q.y -= 0.54 * arc;
                q.y += mix(0.24 * sin(q.x * 3.6 - t * 1.3), -0.46 * band, wave) - energy * 0.22 + ripple * 0.85;

                float2 drift = float2(
                    haze(q * 1.45 - float2(t * 0.42, 0.7)),
                    haze(q * 1.15 + float2(2.0, t * 0.36))
                );
                float2 flow = q + 0.62 * drift;
                float vapor = haze(flow * 1.7 - float2(0.31 * t, 0.0));
                float wisps = haze(flow * float2(2.6, 6.4) + vapor * 0.78 - t * 0.16);
                float h = q.y - 0.54 * wave * band
                    + (0.44 * drift.y + 0.36 * vapor + (1.0 - small) * 0.092 * wisps) * (1.0 - 0.30 * wave);

                float shade = 0.26 * vapor + 0.35 * drift.x - 0.18 * drift.y;
                float offset = p.x + 0.27 + shade;
                float beam = exp(-1.85 * offset * offset);
                float cloud = h + 0.072 * wisps * (1.0 - small) + 0.10 * drift.y;
                float height = p.y + 0.61 * drift.y + 0.15 * vapor;
                float3 air = mix(uTint, uLight, 0.49 + 0.41 * beam);
                float3 sky = mix(air, uTint * 0.54, smoothstep(0.06, 1.57, height) * (0.77 + 0.23 * wave));
                float density = smoothstep(-0.15, 0.28 + 0.06 * wave, cloud);
                float scatter = smoothstep(-0.41, 0.16, h) * (1.0 - smoothstep(0.12, 0.68, cloud));
                sky = mix(sky, mist, (0.22 + 0.69 * beam - 0.08 * wave + 0.09 * small) * scatter);

                float wake = p.y + 0.25 - 0.23 * sin(phase + 0.84 + 2.3 * arc) + 0.26 * vapor;
                float fold = mix(h + 0.34 + 0.37 * drift.x - 0.14 * flow.x, wake, 0.55 * wave);
                float front = smoothstep(-0.32, 0.13, fold);
                float3 base = mix(deep, uTint * 0.94, smoothstep(-0.95, 0.0, h - shade));
                base = mix(base, uLight, 0.52 * front * smoothstep(-0.45, 0.21, h + shade + 0.16));
                float3 col = mix(base, sky, density);
                col = mix(col, deep, 0.44 * (1.0 - front));
                float layer = 1.0 - smoothstep(0.0, 0.21, abs(fold + 0.07 * vapor));
                col = mix(col, uLight, layer * (0.035 + 0.20 * beam));

                float3 keyDir = normalize(float3(-0.50, 0.58, 0.64));
                float key = dot(float3(p, z), keyDir);
                float fill = smoothstep(-0.12, 0.98, dot(p, float2(0.76, -0.65)));
                float rim = arc * arc;
                float diffuse = smoothstep(-0.18, 0.88, key + 0.10 * shade);
                col *= 0.23 + 0.85 * diffuse;
                col = mix(col, mist, 0.18 * smoothstep(0.62, 1.0, key + 0.11 * shade));
                col += uTint * fill * (0.17 + 0.65 * arc);
                col = mix(col, uLight, rim * (0.20 + 0.46 * fill + 0.52 * smoothstep(-0.31, 0.65, key)));
                col = pow(max(col, float3(0.001)), float3(1.0 / max(0.01, uIntensity)));
                col += (grain(coord) - 0.5) * 0.068 * (1.0 - small);

                float3 clamped = clamp(col, 0.0, 1.0);
                return half4(half3(clamped * coverage), half(coverage));
            }
        """.trimIndent()
    }
}
