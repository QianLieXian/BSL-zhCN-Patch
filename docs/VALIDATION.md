# BSL 10.1.10 · v0.1.2 验证范围

- 输入为 Modrinth 版本 `7va59jcf` 的官方原包，并核对平台 SHA-512。
- Java ZIP 文件系统验证 `shaders/`、`shaders.properties`、主世界入口和语言文件。模拟旧式反斜杠包，验证会被 Java 按路径读取失败。
- 输出 ZIP 通过 CRC 检查，五个修改文件与清单相符，未修改条目与原包一致；输入原包保留不变。
- 已通过 PowerShell 7 合并及回归；尚未验证 Windows PowerShell 5.1 下的本次发布入口，或游戏内着色器编译与帧率。
- 发布包只含补丁，不含完整光影。
