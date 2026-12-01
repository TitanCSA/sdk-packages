# Interceptor Keyboard Mouse READ for Java

## Install with Maven

Add the following repository and dependency to your project's `pom.xml`.

```xml
<repositories>
  <repository>
    <id>jitpack</id>
    <url>https://jitpack.io</url>
  </repository>
</repositories>
<dependencies>
  <dependency>
    <groupId>com.github.TitanCSA</groupId>
    <artifactId>sdk-packages</artifactId>
    <version>read-java-v1.0.11-r3</version>
  </dependency>
</dependencies>
```

The [TitanCSA Maven channel](../../README.md#rust-java-php-ruby-and-dart) also offers the Java SDK.

Use Java 22 or later on Windows x64. Install the matching signed READ demo 1.0.11.26. Download the [C bridge archive](https://github.com/TitanCSA/sdk-packages/releases/tag/keyboard-mouse-read-bindings-v1.0.11.26), verify its SHA-256, and extract `InterceptorReadC.dll`. Run your application as administrator and close the input viewer first.

For a classpath application, add `--enable-native-access=ALL-UNNAMED` to the JVM command line.

```java
import io.github.titancsa.interceptorread.Client;
import java.nio.file.Path;

try (Client read = Client.open(Path.of(absoluteBridgePath))) {
    System.out.println(read.listDevices());
    for (Client.Input input : read.receive(500)) {
        read.send(input);
    }
}
```

Use the input's device and the corresponding keyboard or mouse packet. `send` submits one packet. A wait timeout returns an empty list. `Client.WindowsError.code()` exposes the Windows status code. The first successful capture starts the demo's per-boot timer.

[Driver and C++ SDK documentation](https://titancsa.github.io/projects/interceptor-keyboard-mouse-read/)
