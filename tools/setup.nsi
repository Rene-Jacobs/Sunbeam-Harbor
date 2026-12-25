Unicode True
ManifestDPIAware True
RequestExecutionLevel user
SetCompressor /SOLID zlib
SetDatablockOptimize on
CRCCheck force
Name "Sunbeam Harbor"
OutFile "${DEST}"
InstallDir "$LOCALAPPDATA\Programs\Sunbeam Harbor"
Icon "${ART}"
UninstallIcon "${ART}"
BrandingText "Sunbeam Harbor   •   ${VERSION}"
VIProductVersion "${WINVER}"
VIAddVersionKey "ProductName" "Sunbeam Harbor"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "Sunbeam Harbor Setup"
VIAddVersionKey "FileVersion" "${WINVER}"
VIAddVersionKey "LegalCopyright" "Sunbeam Harbor Free Use License"
!include "MUI2.nsh"
!include "x64.nsh"
!include "LogicLib.nsh"
!include "Sections.nsh"
!include "FileFunc.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\SunbeamHarbor"
!define EXE "SunbeamHarbor.exe"
!define LINK "Sunbeam Harbor.lnk"
!define MUI_ICON "${ART}"
!define MUI_UNICON "${ART}"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Welcome to Sunbeam Harbor"
!define MUI_WELCOMEPAGE_TEXT "Harbor Stories and Reading Adventures$\r$\n$\r$\nInstall this offline prerelease for your Windows account. Close the game before updating. Your profiles, settings and learning history stay in their separate data folder."
!insertmacro MUI_PAGE_WELCOME
!define MUI_LICENSEPAGE_BUTTON "Next >"
!define MUI_LICENSEPAGE_TEXT_BOTTOM "Review the terms for the game. Component notices are included in the game folder."
!insertmacro MUI_PAGE_LICENSE "${PAYLOAD}\Sunbeam Harbor License.txt"
!define MUI_PAGE_CUSTOMFUNCTION_PRE PickDirectory
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_NOTCHECKED
!insertmacro MUI_PAGE_FINISH
!define MUI_UNCONFIRMPAGE_TEXT_TOP "Remove Sunbeam Harbor for this Windows account? Local players, progress, settings, backups and exported files will be preserved."
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_UNPAGE_FINISH
!insertmacro MUI_LANGUAGE "English"

Var Previous
Var Staged
Var Backup
Var WantDesktop
Var AppSize

!macro Payload operation
 !insertmacro ${operation} "SunbeamHarbor.exe"
 !insertmacro ${operation} "Controller and keyboard guide.html"
 !insertmacro ${operation} "How to play.txt"
 !insertmacro ${operation} "Licenses.txt"
 !insertmacro ${operation} "Parents and updates.txt"
 !insertmacro ${operation} "Sunbeam Harbor License.txt"
!macroend
!macro IncludeFile file
 File "${PAYLOAD}\${file}"
!macroend
!macro MoveOld file
 ${If} ${FileExists} "$INSTDIR\${file}"
   ClearErrors
   Rename "$INSTDIR\${file}" "$Backup\${file}"
   IfErrors undo
 ${EndIf}
!macroend
!macro Deploy file
 ClearErrors
 Rename "$Staged\${file}" "$INSTDIR\${file}"
 IfErrors removeNew
!macroend
!macro RemoveNew file
 ${Unless} ${FileExists} "$Staged\${file}"
   Delete "$INSTDIR\${file}"
 ${EndUnless}
!macroend
!macro Restore file
 ${If} ${FileExists} "$Backup\${file}"
   Rename "$Backup\${file}" "$INSTDIR\${file}"
 ${EndIf}
!macroend
!macro DropOld file
 Delete "$Backup\${file}"
!macroend
!macro RemoveStage file
 Delete "$Staged\${file}"
!macroend
!macro RemoveInstalled file
 Delete "$INSTDIR\${file}"
!macroend
!macro Fail message
 MessageBox MB_OK|MB_ICONSTOP "${message}" /SD IDOK
 SetErrorLevel 1
 Abort
!macroend

Function PickDirectory
 ${If} $Previous != ""
   Abort
 ${EndIf}
FunctionEnd

Section "Sunbeam Harbor and Start Menu shortcut" Required
 SectionIn RO
 SetShellVarContext current
 SetRegView 64
 ${If} $Previous == ""
   ; A first install must use an empty folder, even in silent mode.
   StrCpy $2 ""
   ClearErrors
   FindFirst $1 $2 "$INSTDIR\*.*"
   loop:
    StrCmp $2 "" empty
    StrCmp $2 "." skip
    StrCmp $2 ".." skip
    FindClose $1
    !insertmacro Fail "Choose an empty folder for the game."
   skip:
    ClearErrors
    FindNext $1 $2
    IfErrors empty
    Goto loop
   empty:
    FindClose $1
   ${If} ${FileExists} "$INSTDIR\${EXE}"
     !insertmacro Fail "The selected folder already contains a game."
   ${EndIf}
   ${If} ${FileExists} "$SMPROGRAMS\${LINK}"
     !insertmacro Fail "A Start Menu shortcut with this name already exists. Move it before installing."
   ${EndIf}
 ${Else}
   ${If} $INSTDIR != $Previous
     !insertmacro Fail "Update the existing installation in its original folder."
   ${EndIf}
   ReadRegStr $0 HKCU "${KEY}" "AppId"
   ${If} $0 != "SunbeamHarbor"
     !insertmacro Fail "The existing installation could not be identified."
   ${EndIf}
   ReadRegDWORD $0 HKCU "${KEY}" "Build"
   ${If} $0 > ${BUILD}
     !insertmacro Fail "A newer Sunbeam Harbor build is already installed."
   ${EndIf}
 ${EndIf}
 ${If} ${SectionIsSelected} 1
   StrCpy $WantDesktop 1
   ${If} ${FileExists} "$DESKTOP\${LINK}"
     ReadRegDWORD $0 HKCU "${KEY}" "Desktop"
     ${If} $0 != 1
       !insertmacro Fail "A desktop shortcut with this name already exists. Move it or clear the desktop option."
     ${EndIf}
   ${EndIf}
 ${Else}
   StrCpy $WantDesktop 0
 ${EndIf}

 ; Stage and roll back on the same volume. Never enumerate user data.
 ClearErrors
 SetOutPath "$INSTDIR"
 IfErrors cannotStage
 GetTempFileName $Staged "$INSTDIR"
 IfErrors cannotStage
 Delete "$Staged"
 CreateDirectory "$Staged"
 IfErrors cannotStage
 StrCpy $Backup "$Staged\old"
 CreateDirectory "$Backup"
 SetOutPath "$Staged"
 SetOverwrite on
 !insertmacro Payload IncludeFile
 WriteUninstaller "$Staged\Uninstall.exe"
 IfErrors undo
 SetOutPath "$INSTDIR"
 !insertmacro Payload MoveOld
 !insertmacro MoveOld "Uninstall.exe"
 !insertmacro Payload Deploy
 !insertmacro Deploy "Uninstall.exe"
 ClearErrors
 CreateShortcut "$SMPROGRAMS\${LINK}" "$INSTDIR\${EXE}" "" "$INSTDIR\${EXE}" 0 SW_SHOWNORMAL "" "Explore Sunbeam Harbor"
 IfErrors removeNew
 ${If} $WantDesktop == 1
   CreateShortcut "$DESKTOP\${LINK}" "$INSTDIR\${EXE}" "" "$INSTDIR\${EXE}" 0 SW_SHOWNORMAL "" "Explore Sunbeam Harbor"
   IfErrors removeNew
 ${Else}
   ReadRegDWORD $0 HKCU "${KEY}" "Desktop"
   ${If} $0 == 1
     Delete "$DESKTOP\${LINK}"
   ${EndIf}
 ${EndIf}

 WriteRegStr HKCU "${KEY}" "AppId" "SunbeamHarbor"
 WriteRegStr HKCU "${KEY}" "DisplayName" "Sunbeam Harbor"
 WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
 WriteRegStr HKCU "${KEY}" "Publisher" "Sunbeam Harbor"
 WriteRegStr HKCU "${KEY}" "DisplayIcon" '"$INSTDIR\${EXE}",0'
 WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
 WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
 WriteRegStr HKCU "${KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
 WriteRegDWORD HKCU "${KEY}" "NoModify" 1
 WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
 WriteRegDWORD HKCU "${KEY}" "Desktop" $WantDesktop
 WriteRegDWORD HKCU "${KEY}" "Build" ${BUILD}
 !insertmacro Payload DropOld
 !insertmacro DropOld "Uninstall.exe"
 RMDir "$Backup"
 RMDir "$Staged"
 ${GetSize} "$INSTDIR" "/S=0K" $AppSize $0 $1
 WriteRegDWORD HKCU "${KEY}" "EstimatedSize" $AppSize
 Goto end

 removeNew:
 !insertmacro Payload RemoveNew
 !insertmacro RemoveNew "Uninstall.exe"
 undo:
 SetOutPath "$INSTDIR"
 !insertmacro Payload Restore
 !insertmacro Restore "Uninstall.exe"
 !insertmacro Payload RemoveStage
 !insertmacro RemoveStage "Uninstall.exe"
 RMDir "$Backup"
 RMDir "$Staged"
 cannotStage:
 !insertmacro Fail "Setup could not replace the game. Close Sunbeam Harbor and run Setup again. Your saved games remain separate."
 end:
SectionEnd

Section "Desktop shortcut" Shortcut
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
 !insertmacro MUI_DESCRIPTION_TEXT ${Required} "Install the Windows game, local narration, guides and licenses for this account."
 !insertmacro MUI_DESCRIPTION_TEXT ${Shortcut} "Add Sunbeam Harbor to your desktop."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Function .onInit
 SetShellVarContext current
 SetRegView 64
 ${IfNot} ${RunningX64}
   !insertmacro Fail "Sunbeam Harbor requires 64-bit Windows."
 ${EndIf}
 ReadRegStr $Previous HKCU "${KEY}" "InstallLocation"
 ${If} $Previous != ""
   StrCpy $INSTDIR $Previous
   ReadRegDWORD $0 HKCU "${KEY}" "Desktop"
   ${If} $0 == 0
     !insertmacro UnselectSection ${Shortcut}
   ${EndIf}
 ${EndIf}
FunctionEnd

Section "Uninstall"
 SetShellVarContext current
 SetRegView 64
 ReadRegStr $0 HKCU "${KEY}" "InstallLocation"
 ReadRegStr $1 HKCU "${KEY}" "AppId"
 ${If} $0 != $INSTDIR
 ${OrIf} $1 != "SunbeamHarbor"
   !insertmacro Fail "This copy is not the registered Sunbeam Harbor installation."
 ${EndIf}
 ClearErrors
 Delete "$INSTDIR\${EXE}"
 IfErrors 0 +4
 MessageBox MB_OK "Close Sunbeam Harbor before removing it." /SD IDOK
 SetErrorLevel 1
 Abort
 !insertmacro Payload RemoveInstalled
 ReadRegDWORD $0 HKCU "${KEY}" "Desktop"
 ${If} $0 == 1
   Delete "$DESKTOP\${LINK}"
 ${EndIf}
 Delete "$SMPROGRAMS\${LINK}"
 DeleteRegKey HKCU "${KEY}"
 Delete "$INSTDIR\Uninstall.exe"
 RMDir "$INSTDIR"
SectionEnd
