from conan import ConanFile
from conan.errors import ConanInvalidConfiguration
from conan.tools.cmake import CMake, cmake_layout
from conan.tools.files import get


class InterceptorReadSDK(ConanFile):
    name = "interceptor-keyboard-mouse-read"
    version = "1.0.11.26"
    license = "MIT"
    description = "Windows x64 C++17 SDK for the matching Interceptor Keyboard Mouse READ demo driver."
    settings = "os", "arch", "compiler", "build_type"
    generators = "CMakeToolchain", "CMakeDeps"

    def validate(self):
        if self.settings.os != "Windows" or self.settings.arch != "x86_64" or self.settings.compiler != "msvc":
            raise ConanInvalidConfiguration("This SDK requires Visual Studio C++ for Windows x64.")

    def layout(self):
        cmake_layout(self)

    def source(self):
        get(self, **self.conan_data["sources"][self.version])

    def build(self):
        cmake = CMake(self)
        cmake.configure()
        cmake.build()

    def package(self):
        CMake(self).install()

    def package_info(self):
        self.cpp_info.libs = ["InterceptorReadSDK"]
        self.cpp_info.set_property("cmake_file_name", "InterceptorRead")
        self.cpp_info.set_property("cmake_target_name", "InterceptorRead::SDK")
