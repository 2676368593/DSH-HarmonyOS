# 发布隐私与安全检查（每次 push / Release 必做）

> 适用于所有向 `2676368593/DSH-HarmonyOS` 的提交、push、tag、workflow 触发与 GitHub Release 上传。**先检查、后推送**。

## 1. 自动化门禁

在仓库根目录运行：

```bash
python tooling/ohos/privacy_release_check.py
```

- 退出码 **0 = 可以继续**（仍需人工审 diff）。
- 退出码 **1 = BLOCKED**：存在凭据/密钥文件、非测试目录的私钥或真实格式 Token、字面签名密码、文档中的本机绝对路径或私有网段 IP 等；必须修复后重跑。
- 脚本只输出脱敏预览（前 3 位…后 2 位），不要把完整值复制到对话、Issue 或日志。

再确认：

```bash
git diff --cached --stat
git status --short
gh api 'repos/2676368593/DSH-HarmonyOS/secret-scanning/alerts?state=open&per_page=100'
```

GitHub secret scanning 应返回 `[]`；若不为空，立即停止发布并轮换泄露凭据。

## 2. 禁止进入仓库 / Release 的资产

- 密码、口令、API Key、访问/刷新 Token、Cookie、会话凭证、配对密钥
- 私钥/密钥库/证书/签名 profile：`.p12 .pfx .jks .keystore .pem .key .cer .crt .p7b .p7c .mobileprovision .provisionprofile .env .kdbx`、`id_rsa` 等
- **已签名 HAP/APK/AAB**（只允许未签名包；本地签名证书与口令只留本机）
- 真实设备序列号/IMEI/UDID、账号手机号/邮箱、真实局域网或内网 IP、端口扫描结果、本机绝对路径（`C:\Users\<用户名>`、`D:\<工作目录>`、`/Users/<真实用户>`）
- 含上述信息的截图、日志、录屏、二维码、测试输出

## 3. 测试夹具与误报

上游 `packages/dartssh2/test/fixtures/`、`runtime/tests/` 等目录中的 SSH 私钥和 `sk-test-…` 均为公开测试夹具/显式假值，脚本只列为 warning；仍需确认不是真实凭证。不得新增真实格式密钥到测试；不得把 warning 当成可以忽略真实秘密的理由。

## 4. Release 资产清单（不可多传）

- `dshos-<version>-release-unsigned.hap`（必须 `debug=false`、`buildMode=release`，且不含签名块/签名材料）
- `SHA256SUMS-<version>.txt`（只列 unsigned 包）
- `RELEASE-NOTES-<version>.md`（不写内网 IP/本机路径/签名证书信息/账号信息）
- 如确需上传，额外校验和/文档也先过同一门禁；**永不**上传 `*-signed.hap`、调试包、`.p12/.p7b`、环境变量文件。

上传前对最终文件再次扫描/核对 SHA-256，并确认 Release 资产列表没有多余文件；上传后复查下载链接和 `SHA256SUMS` 内容一致。

## 5. 提交信息与截图

- commit message / PR / Release notes 不写密码、内网 IP、设备序列号、个人账号。
- 截图前遮挡账号手机号、余额、二维码配对密钥、通知与聊天内容；发布只保留产品界面与设计实拍。
- 发现历史泄露：立即轮换相应凭据，清理 HEAD 与后续提交，并评估是否需要重写历史/清理 Release；不要只是删当前文件就当作已解决。
