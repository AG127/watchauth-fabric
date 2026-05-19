# Running fabric-samples on Windows

Most samples use **bash** and **Docker** (same as on macOS). You do **not** need to rewrite every script.

## 1. Install prerequisites

- **Git for Windows** — includes **Git Bash** (`bash.exe`), used by the wrappers below:  
  https://git-scm.com/download/win  
- **Docker Desktop for Windows** (for test network and chaincode):  
  https://docs.docker.com/desktop/install/windows-install/  
- **Fabric binaries and config** — follow the [Fabric install docs](https://hyperledger-fabric.readthedocs.io/en/latest/install.html) (peer, configtxgen, etc. on `PATH` or under `fabric-samples/bin` as documented).
- **Maven & Gradle** (Java samples) — from repo root:

```powershell
.\scripts\windows\install-maven-gradle.ps1
```

Downloads official ZIPs into `%LOCALAPPDATA%\JavaTools` and adds `mvn` / `gradle` to your **user** `PATH` (open a new terminal afterward). If Maven is already installed, only Gradle is added.

Optional: **WSL 2** — you can instead open a WSL terminal and run `./test-network/network.sh` directly from a Linux path.

## 2. Run the test network from PowerShell

From the repo root:

```powershell
.\test-network\network.ps1 up
.\test-network\network.ps1 down
```

Or call the generic helper (path is relative to **fabric-samples** root):

```powershell
.\scripts\windows\Invoke-BashScript.ps1 test-network/network.sh up
.\scripts\windows\Invoke-BashScript.ps1 test-network/deploy-chaincode.sh -ccn basic -ccp ../asset-transfer-basic/chaincode-go -ccl go
```

Pass the **same arguments** you would pass to `network.sh`.

## 3. WatchAuth backend (no bash required)

```powershell
cd watchauth-backend
.\run-dev.ps1
```

Optional Spring args:

```powershell
.\run-dev.ps1 -- --server.port=8081
```

JWT demo hints (same as `generate-jwt.sh`):

```powershell
.\generate-jwt.ps1
```

## 4. Flutter app on Windows

See `watchauth_flutter/README.md` (Visual Studio C++ workload + `flutter run -d windows`).

## Why not convert every `.sh` file?

There are many interdependent scripts. The supported approach on Windows is **Git Bash** (or WSL) plus thin **`.ps1` launchers** for common entry points. Add more wrappers by copying `test-network/network.ps1` and changing the path passed to `Invoke-BashScript.ps1`.
