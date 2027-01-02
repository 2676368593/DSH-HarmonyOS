# DSH-HarmonyOS 仓库工作约定（必须遵守）

## 每次 push / 发布前的隐私与安全门禁（不可跳过）

1. **先检查，后推送**。任何 `git push`、tag、GitHub Release 资产上传、CI 触发前，先运行：
   ```bash
   python tooling/ohos/privacy_release_check.py
   ```
   必须 **PASS（退出码 0）**；有 HARD FAILURE 时禁止推送/发布，先修复并重新扫描。
2. 再检查 `git diff --cached --stat` 与敏感路径差异；确认暂存区没有意外带入本地文件。
3. 检查 GitHub secret scanning alerts 为空：`gh api repos/2676368593/DSH-HarmonyOS/secret-scanning/alerts?state=open`。
4. **严禁进入仓库或 Release 的内容**：真实密码、API Key、Token、Cookie、私钥/密钥库、证书与签名 profile、`.p12/.p7b/.jks/.keystore/.pem/.env`、带签名的 HAP/APK、真实设备序列号/IMEI/账号手机号、真实局域网 IP、本机用户目录绝对路径、内网地址与个人身份信息。
5. **Release 只发布 unsigned 安装包 + SHA256 校验和 + 发布说明**；已签名安装包永远不推仓库/Release（本地仅用于真机验证）。
6. 测试夹具里的 fake key / SSH 测试密钥只能留在测试目录、必须明显是假值；不得将真实凭证放入测试、文档、截图、日志或 commit message。
7. 发布说明和 README 不写本机绝对路径或内网 IP；截图/日志上传前检查是否包含手机号、邮箱、Token、二维码配对密钥等。

完整说明见 [docs/RELEASE-PRIVACY.md](docs/RELEASE-PRIVACY.md)。
