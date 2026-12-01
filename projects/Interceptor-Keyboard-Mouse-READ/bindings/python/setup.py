from pathlib import Path
import platform

from setuptools import setup
from wheel.bdist_wheel import bdist_wheel


class WindowsWheel(bdist_wheel):
    def finalize_options(self):
        super().finalize_options()
        self.root_is_pure = False

    def get_tag(self):
        return "py3", "none", "win_amd64"

    def run(self):
        bridge = Path(__file__).with_name("interceptor_keyboard_mouse_read") / "InterceptorReadC.dll"
        if platform.system() != "Windows" or not bridge.is_file():
            raise RuntimeError("Build and stage the Windows x64 InterceptorReadC.dll first.")
        super().run()


setup(cmdclass={"bdist_wheel": WindowsWheel})
