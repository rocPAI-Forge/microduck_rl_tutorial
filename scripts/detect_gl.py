#!/usr/bin/env python3
"""Pick the MuJoCo offscreen GL backend for this container.

Prints one word, ``egl`` or ``osmesa``, on stdout.

``egl`` is chosen only when an EGL context opens AND its renderer is a real
GPU (not a Mesa software rasterizer). Radeon / Ryzen AI parts with a graphics
engine pass this check. Instinct accelerators have no graphics engine, so EGL
fails or lands on llvmpipe and the lab keeps the CPU OSMesa renderer.

Diagnostics go to stderr so the entrypoint can log them.
"""
import os
import sys

SOFTWARE = ("llvmpipe", "softpipe", "swrast", "lavapipe")


def main() -> int:
    os.environ["MUJOCO_GL"] = "egl"
    os.environ["PYOPENGL_PLATFORM"] = "egl"
    try:
        import mujoco
        from OpenGL import GL

        ctx = mujoco.GLContext(64, 64)
        ctx.make_current()
        renderer = GL.glGetString(GL.GL_RENDERER).decode(errors="replace")
    except Exception as exc:  # any EGL/driver failure means: stay on OSMesa
        print(f"detect_gl: EGL unavailable ({type(exc).__name__}: {exc})", file=sys.stderr)
        print("osmesa")
        return 0
    if any(s in renderer.lower() for s in SOFTWARE):
        print(f"detect_gl: EGL renderer is software ({renderer})", file=sys.stderr)
        print("osmesa")
        return 0
    print(f"detect_gl: EGL renderer {renderer}", file=sys.stderr)
    print("egl")
    sys.stdout.flush()
    # Skip interpreter teardown: PyOpenGL's EGL context cleanup can raise
    # a harmless EGLError at exit, which would look like a failure in logs.
    os._exit(0)


if __name__ == "__main__":
    sys.exit(main())
