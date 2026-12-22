"""Exercise Godot 4.7.2 buffer lifetime logic with a counting GL stub, no GPU.
Pass drivers/gles3/storage/render_scene_buffers_gles3.cpp from tag 4.7.2-stable.
Only _check_render_buffers and the two corresponding clear methods are executed.
"""
import hashlib
import pathlib
import re
import subprocess
import sys
import tempfile

source = pathlib.Path(sys.argv[1]).read_bytes()
if hashlib.sha256(source).hexdigest() != "eed85d446a818f3ffbdac02b3461f297fb40f58cf938aea88b3a641cb0b47155":
    raise SystemExit("Expected original Godot 4.7.2-stable source")
text = source.decode()
methods = []
for name in ("_check_render_buffers", "_clear_msaa3d_buffers", "_clear_intermediate_buffers"):
    start = text.index("void RenderSceneBuffersGLES3::" + name + "()")
    methods.append(text[start:text.index("\n}", start) + 2])
code = "\n".join(methods)
stub = r"""
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <vector>
#define ANDROID_ENABLED
#define ERR_FAIL_COND(x) assert(!(x))
#define WARN_PRINT(x) assert(false)
#define WARN_PRINT_ONCE(x) assert(false)
using GLuint = unsigned;
using GLenum = unsigned;
using GLsizei = int;
static unsigned allocated, released;
void glGenFramebuffers(int n, GLuint *id) { assert(n==1); *id=++allocated; }
void glDeleteFramebuffers(int n, GLuint *id) { assert(n==1 && *id); ++released; }
void glGenTextures(int, GLuint *id) { *id=1; }
void glGenRenderbuffers(int, GLuint *id) { *id=1; }
int glCheckFramebufferStatus(int) { return 1; }
void _rt_attach_textures(...) {}
namespace RSE { enum { VIEWPORT_MSAA_DISABLED=0, VIEWPORT_SCALING_3D_MODE_OFF=0 }; }
namespace GLES3 {
struct Config {
    bool rt_msaa_supported=true, rt_msaa_multiview_supported=false;
    int msaa_max_samples=4;
    static Config* get_singleton() { static Config c; return &c; }
};
struct TextureStorage {
    enum { system_fbo=0 };
    static TextureStorage* get_singleton() { static TextureStorage t; return &t; }
};
struct Utilities {
    static Utilities* get_singleton() { static Utilities u; return &u; }
    void texture_allocated_data(...) {}
    void render_buffer_allocated_data(...) {}
    void texture_free_data(...) {}
    void render_buffer_free_data(...) {}
};
}
struct RenderSceneBuffersGLES3 {
    int view_count=1, scaling_3d_mode=0;
    bool apply_environment_effects_in_post=false, apply_canvas_bg_exposure=false;
    int color_internal_format=0, color_format=0, color_type=0, color_format_size=4;
    struct { int x=360,y=202; } internal_size;
    struct FBDEF { GLuint color=0,depth=0,fbo=0; } internal3d;
    struct : FBDEF {
        int samples=1,mode=0;
        bool check_fbo_cache=false,needs_resolve=false;
        std::vector<FBDEF> cached_fbos;
    } msaa3d;
    void _check_render_buffers();
    void _clear_msaa3d_buffers();
    void _clear_intermediate_buffers();
};
"""
for token in sorted(set(re.findall(r'\bGL_[A-Z_0-9]+', code))):
    stub += f"#define {token} 1\n"
for func in sorted(set(re.findall(r'\bgl[A-Z]\w+\(', code))):
    if func not in stub:
        stub += "void " + func + "...) {}\n"
main = r"""
int main() {
    puts("EXT,scaled,post,MSAA,checks,created,deleted,unreleased");
    for (int ext : {0,1}) for (int scale : {0,1}) for (int post : {0,1}) for (int ms : {0,1}) {
        allocated=released=0;
        GLES3::Config::get_singleton()->rt_msaa_supported=ext;
        RenderSceneBuffersGLES3 b;
        b.scaling_3d_mode=scale;
        b.apply_environment_effects_in_post=post;
        b.msaa3d.mode=ms;
        for (int i=0;i<120;i++) b._check_render_buffers();
        b._clear_msaa3d_buffers();
        b._clear_intermediate_buffers();
        printf("%d,%d,%d,%d,120,%u,%u,%u\n",ext,scale,post,ms,allocated,released,allocated-released);
        assert(allocated-released == (ext && ms && (scale || post) ? 119U : 0U));
    }
}
"""
with tempfile.TemporaryDirectory() as directory:
    exe = str(pathlib.Path(directory) / "check")
    subprocess.run(["c++", "-std=c++17", "-x", "c++", "-", "-o", exe],
                   input=stub + code + main, text=True, check=True)
    subprocess.run([exe], check=True)
