from conan import ConanFile
from conan.errors import ConanInvalidConfiguration

class Anura(ConanFile):
    name = "Anura"
    version = "2026-12-29" # Simply put here the date of the last tweak

    settings = [
        "os",
        "arch",
        "compiler",
        "build_type",
    ]

    # Minimal organically growing set to keep the Steam build alive
    requires = [
        "boost/1.88.0",
        "cairo/1.18.4",
        "freetype/2.13.2",
        "glew/2.2.0",
        "libwebp/1.5.0", # 1.6.0 wants -mavx2 which breaks builds on SteamOS
        "sdl_image/2.8.2",
        "sdl_ttf/2.24.0",
        "sdl/2.28.3",
        "vorbis/1.3.7",
    ]

    generators = [
        "CMakeDeps",
        "CMakeToolchain",
    ]

    default_options = {
        # Force static libs by default
        "*:shared": False,
    }

    def validate(self):
        # Our CMakeLists.txt builds anura as ISO C++17, so build the
        # dependencies with exactly the same standard. Not a GNU dialect, as
        # we build for several platforms, and an unset cppstd would fall back
        # to the compiler default.
        cppstd = self.settings.get_safe("compiler.cppstd")
        if str(cppstd) != "17":
            raise ConanInvalidConfiguration(
                f"Anura needs ISO C++17, got compiler.cppstd={cppstd}. "
                "Pass '-s compiler.cppstd=17'."
            )
