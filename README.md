# Revit BOQ RMUTI — OTA One-Line Installer

Public bootstrapper for installing and updating **Revit BOQ RMUTI** (pyRevit Extension + `revit-boq` AI MCP Server) from the private repository.

## Installation / OTA Update (Windows PowerShell)

```powershell
irm https://raw.githubusercontent.com/filterarch-hue/revit-boq-installer/main/install_ota.ps1 | iex
```

### Requirements
- Windows 10/11 with **Git for Windows** and access to `filterarch-hue/REVIT-BOQ-RMUTI`
- **Autodesk Revit** + **pyRevit**
- **Python 3.11+** (optional, for registering `revit-boq` AI MCP Server in Antigravity / Claude / Codex)
