!include "MUI2.nsh"

!ifndef STAGE_DIR
  !error "STAGE_DIR is required"
!endif

!ifndef OUTPUT_FILE
  !error "OUTPUT_FILE is required"
!endif

!ifndef APP_VERSION
  !define APP_VERSION "0.0.0"
!endif

!define APP_NAME "QiuAi-design"
!define APP_PUBLISHER "QiuAi-design"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\QiuAi-design"

Unicode True
Name "${APP_NAME}"
OutFile "${OUTPUT_FILE}"
InstallDir "$LOCALAPPDATA\QiuAi-design"
InstallDirRegKey HKCU "${UNINSTALL_KEY}" "InstallLocation"
RequestExecutionLevel user
SetCompressor /SOLID lzma

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "SimpChinese"

Function .onInit
  SetShellVarContext current
FunctionEnd

Section "Install"
  SetOutPath "$INSTDIR"
  File /r "${STAGE_DIR}\*"

  ExecWait '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -ExecutionPolicy Bypass -File "$INSTDIR\support\Install-QiuAiDesign.ps1" -Mode online -InstallDir "$INSTDIR"' $0
  StrCmp $0 0 +3
  MessageBox MB_ICONSTOP "QiuAi-design installation failed."
  Abort

  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\QiuAi-design"
  CreateShortCut "$DESKTOP\QiuAi-design.lnk" "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" '-ExecutionPolicy Bypass -File "$INSTDIR\support\Start-QiuAi-design.ps1"'
  CreateShortCut "$SMPROGRAMS\QiuAi-design\QiuAi-design.lnk" "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" '-ExecutionPolicy Bypass -File "$INSTDIR\support\Start-QiuAi-design.ps1"'
  CreateShortCut "$SMPROGRAMS\QiuAi-design\Stop QiuAi-design.lnk" "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" '-ExecutionPolicy Bypass -File "$INSTDIR\support\Stop-QiuAi-design.ps1"'
  CreateShortCut "$SMPROGRAMS\QiuAi-design\Uninstall QiuAi-design.lnk" "$INSTDIR\Uninstall.exe"

  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${APP_VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  ExecWait '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -ExecutionPolicy Bypass -File "$INSTDIR\support\Stop-QiuAi-design.ps1"'
  Delete "$DESKTOP\QiuAi-design.lnk"
  Delete "$SMPROGRAMS\QiuAi-design\QiuAi-design.lnk"
  Delete "$SMPROGRAMS\QiuAi-design\Stop QiuAi-design.lnk"
  Delete "$SMPROGRAMS\QiuAi-design\Uninstall QiuAi-design.lnk"
  RMDir "$SMPROGRAMS\QiuAi-design"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
SectionEnd
