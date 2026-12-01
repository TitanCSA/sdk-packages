Gem::Specification.new do |spec|
  spec.name = "interceptor_keyboard_mouse_read"
  spec.version = "1.0.11"
  spec.summary = "Windows x64 Ruby SDK for Interceptor Keyboard Mouse READ demo 1.0.11.26"
  spec.authors = ["TitanCSA"]
  spec.homepage = "https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"
  spec.require_paths = ["lib"]
  spec.add_dependency "fiddle", ">= 1.1", "< 2"
  spec.platform = Gem::Platform.new("x64-mingw-ucrt")
  spec.files = ["lib/interceptor_read.rb", "lib/interceptor_read/InterceptorReadC.dll", "README.md", "LICENSE"]
end
