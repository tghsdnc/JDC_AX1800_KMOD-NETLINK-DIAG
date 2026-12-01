# JDC AX1800 (LibWrt) kmod-netlink-diag 云编译

用 GitHub Actions + ImmortalWrt 官方 SDK 编译 `kmod-netlink-diag`（`netlink_diag.ko`），
产出可直接 `apk add` 的包。

目标设备（已通过 SSH 从 root@192.168.0.1 确认）：

| 项目 | 值 |
| --- | --- |
| 固件 | LibWrt 25.12.2（r38135-0c4cd0f9920a，软件源为 ImmortalWrt 25.12.2） |
| 平台 | qualcommax / ipq60xx |
| 架构 | aarch64_cortex-a53 |
| 内核 | 6.12.103 |
| vermagic | `6.12.103 SMP preempt mod_unload aarch64` |
| 包管理器 | apk |

## 不绑定构建哈希

OpenWrt 的 kmod 包默认带一条硬依赖 `kernel = <版本>~<构建哈希>-rN`（来自 SDK 的
`include/kernel.mk` 里的 `EXTRA_DEPENDS`），哈希不同就装不上。
工作流在编译前把这行 `EXTRA_DEPENDS` 清空，所以产出的 apk 不再要求哈希一致。

注意：内核加载模块时仍会校验 vermagic（版本号、SMP/preempt 等），
所以内核版本必须一致，这里是 `6.12.103`。工作流会打印模块 vermagic，
内核版本不同直接报错，其余标志不同给出 warning。

路由器内核哈希是 `0fc3961c…`，ImmortalWrt 官方 25.12.2 的是 `cc8a6bc6…`，
两者不同，所以官方 kmods 源里的包装不上，这也是要去掉哈希依赖的原因。

## 使用

1. Actions → **Build kmod-netlink-diag** → Run workflow（修改工作流文件并推送到 main 也会自动运行）。
2. 产物在 Artifacts，同时发布到 Releases。
3. 安装到路由器（PowerShell，使用你的 SSH 密钥，无需密码）：

```powershell
.\scripts\Deploy-ToRouter.ps1                       # 需要 gh，取最新 Release
.\scripts\Deploy-ToRouter.ps1 -ApkPath .\kmod-netlink-diag-6.12.103-r1.apk
```

脚本会 scp 到 `/tmp`，执行 `apk add --allow-untrusted`，再 `modprobe netlink_diag`。
手动安装等价于：

```sh
apk add --allow-untrusted ./kmod-netlink-diag-*.apk
modprobe netlink_diag
```

## 换版本 / 换设备

Run workflow 时可修改 `version`、`target`、`subtarget`、`expected_vermagic`。
