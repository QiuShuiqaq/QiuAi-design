# InvokeAI Local Dev

Start the local development server:

```powershell
powershell -ExecutionPolicy Bypass -File .\local-dev\Start-InvokeAI-Dev.ps1
```

Stop the local development server:

```powershell
powershell -ExecutionPolicy Bypass -File .\local-dev\Stop-InvokeAI-Dev.ps1
```

Notes:

- Repo path: `D:\Workspace\InvokeAI`
- Runtime root: `D:\Workspace\InvokeAI\.local\invokeai-dev-root`
- App URL: `http://127.0.0.1:9090`
- Logs: `.local/invokeai-dev-stdout.log` and `.local/invokeai-dev-stderr.log`
- Models dir: `C:\Users\admin\invokeai\models`
- Frontend source: `invokeai/frontend/web`
- Backend source: `invokeai/`

See `InvokeAI-开发环境启动说明.md` for the Chinese walkthrough.
