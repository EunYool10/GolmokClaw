; 골목 뽑기방 설치 프로그램 (NSIS 3, Modern UI 2)
; makensis -INPUTCHARSET UTF8 -DVERSION=1.26.4 installer\GolmokClaw.nsi
Unicode true
!include "MUI2.nsh"

!define APPNAME "골목 뽑기방"
!define APPID "GolmokClaw"
!ifndef VERSION
  !define VERSION "1.26.4"
!endif
!define PUBLISHER "은율"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPID}"

Name "${APPNAME}"
OutFile "..\build\GolmokClaw-Setup-${VERSION}.exe"
InstallDir "$LOCALAPPDATA\Programs\${APPID}"
InstallDirRegKey HKCU "Software\${APPID}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "${APPNAME} ${VERSION}"
ShowInstDetails show
ShowUninstDetails show

VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=1042 "ProductName" "${APPNAME}"
VIAddVersionKey /LANG=1042 "FileDescription" "${APPNAME} 설치"
VIAddVersionKey /LANG=1042 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1042 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=1042 "CompanyName" "${PUBLISHER}"
VIAddVersionKey /LANG=1042 "LegalCopyright" "저작권 소유: ${PUBLISHER}"

!define MUI_ICON "icon.ico"
!define MUI_UNICON "icon.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "welcome.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "welcome.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "header.bmp"
!define MUI_ABORTWARNING

!define MUI_WELCOMEPAGE_TITLE "골목 뽑기방 설치"
!define MUI_WELCOMEPAGE_TEXT "늦은 밤 골목의 작은 인형뽑기 가게를 걸어 다니며 인형을 뽑는 게임입니다.$\r$\n$\r$\n설치할 폴더:$\r$\n$INSTDIR$\r$\n$\r$\n폴더는 다음 화면에서 바꿀 수 있습니다. 계속하려면 [다음]을 누르세요."
!insertmacro MUI_PAGE_WELCOME

!define MUI_PAGE_HEADER_TEXT "설치할 폴더"
!define MUI_PAGE_HEADER_SUBTEXT "게임을 넣을 폴더의 경로를 확인해 주세요."
!define MUI_DIRECTORYPAGE_TEXT_TOP "골목 뽑기방을 아래 폴더에 설치합니다.$\r$\n다른 폴더에 설치하려면 [찾아보기]를 눌러 고르세요. 준비가 되면 [설치]를 누르세요."
!define MUI_DIRECTORYPAGE_TEXT_DESTINATION "설치할 폴더"
!insertmacro MUI_PAGE_DIRECTORY

!define MUI_PAGE_HEADER_TEXT "설치하고 있습니다"
!define MUI_PAGE_HEADER_SUBTEXT "설치 위치: $INSTDIR"
!define MUI_INSTFILESPAGE_FINISHHEADER_TEXT "설치를 마쳤습니다"
!define MUI_INSTFILESPAGE_FINISHHEADER_SUBTEXT "설치 위치: $INSTDIR"
!define MUI_INSTFILESPAGE_ABORTHEADER_TEXT "설치를 끝내지 못했습니다"
!define MUI_INSTFILESPAGE_ABORTHEADER_SUBTEXT "설치 위치: $INSTDIR"
!insertmacro MUI_PAGE_INSTFILES

!define MUI_FINISHPAGE_TITLE "설치가 끝났습니다"
!define MUI_FINISHPAGE_TEXT "골목 뽑기방을 아래 폴더에 설치했습니다.$\r$\n$\r$\n$INSTDIR$\r$\n$\r$\n바탕 화면과 시작 메뉴에 바로 가기를 만들었습니다."
!define MUI_FINISHPAGE_RUN "$INSTDIR\GolmokClaw.exe"
!define MUI_FINISHPAGE_RUN_TEXT "지금 골목 뽑기방 실행하기"
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!define MUI_PAGE_HEADER_TEXT "제거하고 있습니다"
!define MUI_PAGE_HEADER_SUBTEXT "제거 위치: $INSTDIR"
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "Korean"

!macro InstallFile SRC NAME
  DetailPrint "파일 설치: $INSTDIR\${NAME}"
  SetDetailsPrint none
  File "/oname=${NAME}" "${SRC}"
  SetDetailsPrint both
!macroend

Section "install"
  SetOutPath "$INSTDIR"
  ; 게임이 켜져 있으면 파일이 잠겨 있으니 잠깐 기다린다
  StrCpy $R2 0
  wait_exe:
  IfFileExists "$INSTDIR\GolmokClaw.exe" 0 exe_free
  ClearErrors
  Delete "$INSTDIR\GolmokClaw.exe"
  IfErrors 0 exe_free
  IntOp $R2 $R2 + 1
  IntCmp $R2 20 exe_free 0 exe_free
  Sleep 500
  Goto wait_exe
  exe_free:
  !insertmacro InstallFile "..\exe\GolmokClaw.exe" "GolmokClaw.exe"
  !insertmacro InstallFile "..\LICENSES.txt" "LICENSES.txt"
  !insertmacro InstallFile "..\assets\fonts\OFL.txt" "OFL-나눔글꼴.txt"
  !insertmacro InstallFile "..\assets\fonts\Galmuri-OFL.txt" "OFL-갈무리.txt"
  !insertmacro InstallFile "..\assets\fonts\Gaegu-OFL.txt" "OFL-개구.txt"
  !insertmacro InstallFile "..\assets\fonts\Jua-OFL.txt" "OFL-주아.txt"
  !insertmacro InstallFile "..\assets\fonts\DoHyeon-OFL.txt" "OFL-도현.txt"
  !insertmacro InstallFile "..\assets\fonts\BlackHanSans-OFL.txt" "OFL-검은고딕.txt"
  !insertmacro InstallFile "..\assets\fonts\YeonSung-OFL.txt" "OFL-연성.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\CuteFont-OFL.txt" "OFL-큐트.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\EastSeaDokdo-OFL.txt" "OFL-동해독도.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\Gugi-OFL.txt" "OFL-구기.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\HiMelody-OFL.txt" "OFL-하이멜로디.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\KirangHaerang-OFL.txt" "OFL-기랑해랑.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\SingleDay-OFL.txt" "OFL-싱글데이.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\SongMyung-OFL.txt" "OFL-송명.txt"
  !insertmacro InstallFile "..\assets\fonts\tag\Stylish-OFL.txt" "OFL-스타일리시.txt"
  DetailPrint "제거 프로그램 생성: $INSTDIR\Uninstall.exe"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\${APPNAME}"
  CreateShortcut "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk" "$INSTDIR\GolmokClaw.exe"
  CreateShortcut "$SMPROGRAMS\${APPNAME}\${APPNAME} 제거.lnk" "$INSTDIR\Uninstall.exe"
  CreateShortcut "$DESKTOP\${APPNAME}.lnk" "$INSTDIR\GolmokClaw.exe"
  WriteRegStr HKCU "Software\${APPID}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "${APPNAME}"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${UNKEY}" "Publisher" "${PUBLISHER}"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\GolmokClaw.exe"
  WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  Delete "$INSTDIR\GolmokClaw.exe"
  Delete "$INSTDIR\LICENSES.txt"
  Delete "$INSTDIR\OFL-나눔글꼴.txt"
  Delete "$INSTDIR\OFL-갈무리.txt"
  Delete "$INSTDIR\OFL-개구.txt"
  Delete "$INSTDIR\OFL-주아.txt"
  Delete "$INSTDIR\OFL-도현.txt"
  Delete "$INSTDIR\OFL-검은고딕.txt"
  Delete "$INSTDIR\OFL-연성.txt"
  Delete "$INSTDIR\OFL-큐트.txt"
  Delete "$INSTDIR\OFL-동해독도.txt"
  Delete "$INSTDIR\OFL-구기.txt"
  Delete "$INSTDIR\OFL-하이멜로디.txt"
  Delete "$INSTDIR\OFL-기랑해랑.txt"
  Delete "$INSTDIR\OFL-싱글데이.txt"
  Delete "$INSTDIR\OFL-송명.txt"
  Delete "$INSTDIR\OFL-스타일리시.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk"
  Delete "$SMPROGRAMS\${APPNAME}\${APPNAME} 제거.lnk"
  RMDir "$SMPROGRAMS\${APPNAME}"
  Delete "$DESKTOP\${APPNAME}.lnk"
  DeleteRegKey HKCU "${UNKEY}"
  DeleteRegKey HKCU "Software\${APPID}"
SectionEnd
