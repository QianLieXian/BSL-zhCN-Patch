# v0.1.1 · BSL 10.1.10 简体中文覆盖补丁与 1070 Ti 优化魔改补丁

**先从 [BSL 官网](https://capttatsu.com/bslshaders/)／[官方下载入口](https://capttatsu.com/bslshaders/download.html) 下载原版 BSL 10.1.10，再安装补丁。** [对应官方 Modrinth 版本](https://modrinth.com/shader/bsl-shaders/version/7va59jcf)。原作者：Capt Tatsu。

## 普通用户：纯汉化覆盖包

下载 `BSL_10.1.10_zhCN_Overlay_v0.1.1.zip`。解压官方原包，将补丁中的 `shaders` 文件夹复制进去合并／覆盖，再把合并后的光影放入 `shaderpacks`。在游戏中选择“简体中文”。只修改语言，不修改渲染算法。

## 可选：1070 Ti 优化魔改补丁

下载 `BSL_10.1.10_zhCN_1070Ti_ModPatch_v0.1.1.zip`，完整解压，双击 `应用优化魔改.cmd`，选择官网下载的原版 ZIP。工具会校验版本、生成并覆盖本地改动，在原 ZIP 旁输出 `BSL_v10.1.10_zhCN_1070Ti.zip`；原版保留。把输出包放入 `shaderpacks`，在光影设置中选“1070 Ti｜保真均衡”。

**这是非官方魔改版，不适用于所有显卡。** 提供保真均衡、高帧流畅、近景彩光、PBR 近景四档；允许自调反射步数和柔和阴影采样。减少开销会损失部分远处投影或细节。彩光档需要支持该功能的 Iris，PBR 档需要对应资源包。其他显卡、驱动和模组环境需自行验证，不保证高帧或固定 FPS。

## 本次更新

BSL 10.1.10 的英文语言文件仅更新了版本号。两版汉化均已同步“关于”页面，覆盖原版 895 个条目。1070 Ti 安装器已适配新版反射代码，保留上游新增的视空间深度判断。

已在 Windows PowerShell 5.1 下验证补丁生成与文件校验。本版尚未在游戏内测试。

仅发布补丁，不含完整光影包。可用 SHA256SUMS.txt 校验下载文件。
