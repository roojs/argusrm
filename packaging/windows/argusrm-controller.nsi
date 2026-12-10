!include "MUI2.nsh"

!define PRODUCT_NAME "Argus RM Controller"
!define PRODUCT_PUBLISHER "roojs"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ArgusController"

!ifndef OUTFILE
  !define OUTFILE "dist-windows\ArgusController-Setup.exe"
!endif
!ifndef INST_SRC
  !define INST_SRC "dist-windows\ArgusController"
!endif
!ifndef PRODUCT_VERSION
  !define PRODUCT_VERSION "0.0.0"
!endif

Name "${PRODUCT_NAME}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\Argus Controller"
RequestExecutionLevel admin
Unicode true

!ifndef MUI_ICON
  !define MUI_ICON "packaging\windows\argusrm.ico"
!endif
!ifndef MUI_UNICON
  !define MUI_UNICON "${MUI_ICON}"
!endif

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Install"
  SetOutPath "$INSTDIR"
  File /r "${INST_SRC}\*.*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateDirectory "$SMPROGRAMS"
  CreateShortcut "$SMPROGRAMS\Argus RM Controller.lnk" "$INSTDIR\bin\argusrm-controller.exe" "" "$INSTDIR\bin\argusrm-controller.exe"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayName" "${PRODUCT_NAME}"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayVersion" "${PRODUCT_VERSION}"
  WriteRegStr HKLM "${UNINST_KEY}" "Publisher" "${PRODUCT_PUBLISHER}"
  WriteRegStr HKLM "${UNINST_KEY}" "UninstallString" "$\"$INSTDIR\uninstall.exe$\""
  WriteRegStr HKLM "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\Argus RM Controller.lnk"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKLM "${UNINST_KEY}"
SectionEnd
