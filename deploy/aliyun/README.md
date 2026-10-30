# 阿里云 ECS 部署

本站是 Hexo 静态网站，服务器只需 Nginx，不需要在服务器运行 Node.js。
GitHub Pages 与 ECS 共用源码；保留 `/myblog/` 和文章原有路径。

## 已准备的服务

- 内容：`/srv/huangkun-blog/releases/<release>/myblog/`
- 当前版本：`/srv/huangkun-blog/current` 符号链接
- 上一版本：`/srv/huangkun-blog/previous-release.txt`
- 独立配置：`/etc/huangkun-blog/nginx.conf`
- 独立 systemd 服务：`huangkun-blog.service`
- 日志：`/var/log/huangkun-blog/`

仓库中的 Nginx 配置仅监听 `127.0.0.1:8780`，用于 SSH 私人预览。
它不会覆盖服务器现有 Nginx 配置或其他应用。

## 发布静态文件

在 PowerShell 中运行（密钥只用本机文件路径）：

```powershell
.\deploy\aliyun\deploy.ps1 -Server <公网IP> -IdentityFile <本机密钥路径>
```

脚本构建 `.deploy-aliyun/<release>/public`、打包并上传，每次生成新版本目录。
它不删除旧版本，不修改已有 Nginx 监听地址。
首次安装服务时，将 `nginx.conf` 和 `huangkun-blog.service` 分别放到上述配置位置及
`/etc/systemd/system/huangkun-blog.service`，再运行：

```sh
systemctl daemon-reload
systemctl enable --now huangkun-blog
curl -I http://127.0.0.1:8780/myblog/
```

私人预览通过 SSH 隧道：

```powershell
ssh -N -L 127.0.0.1:4003:127.0.0.1:8780 -i <本机密钥路径> <用户>@<公网IP>
```

浏览器打开 `http://127.0.0.1:4003/myblog/`。

## 正式域名上线

1. 确认域名已实名、ICP备案完成且接入阿里云；为博客设置 A 记录指向 ECS。
2. 使用正式地址重新构建：
   `-SiteUrl https://<博客域名>/myblog`。
3. 在独立 Nginx 配置中加入正式域名及有效的 TLS 证书，保留所有其他应用配置。
4. 放行必要的 HTTP/HTTPS 端口，并从外部网络测试域名、证书、文章、搜索和 PDF。
5. 验证通过后再更新博客入口。GitHub Pages 原地址继续可用。

大陆 ECS 需要完成备案才可正式对外提供网站服务。仅有服务器、公网 IP 或
可备案服务码，不等于已经拥有已备案的互联网域名。

## 回滚

确认上一版本仍存在后，把 `current` 通过临时符号链接原子切回上一版本目录。
静态文件回滚不需要重启 Nginx；不要删除正在使用的版本目录。
