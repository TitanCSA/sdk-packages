# Interceptor Keyboard Mouse READ for Ruby

## Install the gem

Use the TitanCSA RubyGems channel.

```powershell
gem install interceptor_keyboard_mouse_read --version 1.0.11 --clear-sources --source https://raw.githubusercontent.com/TitanCSA/sdk-packages/d13fb42c766bbb17f803ee0eeab971273708bc9b/rubygems-channel
```

Use Windows x64 RubyInstaller with UCRT and install the matching signed READ demo 1.0.11.26. Run the application as administrator and stop the input viewer before opening capture.

```ruby
require "interceptor_read"

read = InterceptorRead::Client.new
begin
  puts read.list_devices.length
  read.receive(500).each { |input| read.send(input) }
ensure
  read.close
end
```

`receive(milliseconds)` returns a batch. A timeout returns an empty array. Each entry has a `device` and a keyboard or mouse `packet`. Send one input with `send`. Errors expose the Windows code through `InterceptorRead::WindowsError#code`. The first successful capture starts the demo's per-boot timer.

To build from source, build the matching [C bridge](../c/) and stage `InterceptorReadC.dll` in `lib/interceptor_read/`; then run `gem build interceptor_keyboard_mouse_read.gemspec`.
