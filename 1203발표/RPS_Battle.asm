; ==================================================================
;   RPS BATTLE  -  가위바위보 vs 컴퓨터  (화려한 UI 버전)
;   환경 : x86 MASM + Irvine32 라이브러리 (Visual Studio)
;
;   [기능]
;    1. 무지개색 타이틀 배너
;    2. 가위/바위/보 손 모양 ASCII 아트 (나 vs 컴퓨터 마주보기)
;    3. 컴퓨터가 고르는 동안 손 모양이 빠르게 바뀌는 슬롯머신 애니메이션
;    4. 승/패/무 결과 박스 깜빡임 효과
;    5. 상단 점수판 + 게임 종료 시 최종 기록과 승률
;
;   [사용한 Irvine32 함수]
;    Clrscr      : 화면 지우기
;    Gotoxy      : 커서 이동 (DH = 줄, DL = 칸)
;    SetTextColor: 글자색 바꾸기 (EAX = 색)
;    WriteString : 문자열 출력 (EDX = 문자열 주소)
;    WriteDec    : 숫자 출력 (EAX = 숫자)
;    WriteChar   : 문자 1개 출력 (AL = 문자)
;    ReadChar    : 키 1개 입력 (Enter 필요 없음, 결과는 AL)
;    RandomRange : 난수 0 ~ EAX-1
;    Delay       : 잠깐 멈추기 (EAX = 밀리초)
;    WaitMsg     : "Press any key to continue..." 출력 후 키 입력 대기
; ==================================================================

INCLUDE Irvine32.inc

ART_LINE EQU 20                ; 손 그림 한 줄 = 19글자 + 0 = 20바이트
ART_SIZE EQU 120               ; 손 그림 하나 = 6줄 x 20바이트 = 120바이트
BANNER_LINE EQU 60             ; 배너 한 줄 = 59글자 + 0 = 60바이트

; ------------------------------------------------------------------
;  데이터 영역
; ------------------------------------------------------------------
.data

; ----- 타이틀 배너 (5줄, 줄마다 다른 색으로 출력) -----
banner      BYTE "####  ####   ####       ####   ###  ##### ##### #     #####", 0
            BYTE "#   # #   # #           #   # #   #   #     #   #     #    ", 0
            BYTE "####  ####   ###        ####  #####   #     #   #     #### ", 0
            BYTE "#  #  #         #       #   # #   #   #     #   #     #    ", 0
            BYTE "#   # #     ####        ####  #   #   #     #   ##### #####", 0
bannerColor DWORD lightRed, yellow, lightGreen, lightCyan, lightMagenta

subTitle    BYTE "~  Rock  *  Paper  *  Scissors     vs     COMPUTER  ~", 0

; ----- 손 모양 ASCII 아트 -----
;  순서가 중요!  0 = ?(아직 안 냄), 1 = 가위, 2 = 바위, 3 = 보
;  그림 하나가 120바이트이므로  "시작 주소 + 번호 x 120" 으로 원하는 그림을 찾는다.

; ? - player (left side, facing right)
artQL       BYTE "                   ", 0
            BYTE "  +-----------+    ", 0
            BYTE "  |           |    ", 0
            BYTE "  |    ???    |    ", 0
            BYTE "  |           |    ", 0
            BYTE "  +-----------+    ", 0
; Scissors - player (left side, facing right)
artSL       BYTE "    _______        ", 0
            BYTE "---'   ____)____   ", 0
            BYTE "          ______)  ", 0
            BYTE "       __________) ", 0
            BYTE "      (____)       ", 0
            BYTE "---.__(___)        ", 0
; Rock - player (left side, facing right)
artRL       BYTE "    _______        ", 0
            BYTE "---'   ____)       ", 0
            BYTE "      (_____)      ", 0
            BYTE "      (_____)      ", 0
            BYTE "      (____)       ", 0
            BYTE "---.__(___)        ", 0
; Paper - player (left side, facing right)
artPL       BYTE "    _______        ", 0
            BYTE "---'   ____)____   ", 0
            BYTE "          ______)  ", 0
            BYTE "          _______) ", 0
            BYTE "         _______)  ", 0
            BYTE "---.__________)    ", 0
; ? - computer (right side, facing left)
artQR       BYTE "                   ", 0
            BYTE "  +-----------+    ", 0
            BYTE "  |           |    ", 0
            BYTE "  |    ???    |    ", 0
            BYTE "  |           |    ", 0
            BYTE "  +-----------+    ", 0
; Scissors - computer (right side, facing left)
artSR       BYTE "        _______    ", 0
            BYTE "   ____(____   '---", 0
            BYTE "  (______          ", 0
            BYTE " (__________       ", 0
            BYTE "       (____)      ", 0
            BYTE "        (___)__.---", 0
; Rock - computer (right side, facing left)
artRR       BYTE "        _______    ", 0
            BYTE "       (____   '---", 0
            BYTE "      (_____)      ", 0
            BYTE "      (_____)      ", 0
            BYTE "       (____)      ", 0
            BYTE "        (___)__.---", 0
; Paper - computer (right side, facing left)
artPR       BYTE "        _______    ", 0
            BYTE "   ____(____   '---", 0
            BYTE "  (______          ", 0
            BYTE " (_______          ", 0
            BYTE "  (_______         ", 0
            BYTE "    (__________.---", 0

; ----- 화면 글자들 -----
youLabel    BYTE "[  YOU  ]", 0
comLabel    BYTE "[ COMPUTER ]", 0
vsTxt       BYTE "VS", 0
menuTxt     BYTE "[1] Scissors     [2] Rock     [3] Paper     [0] Quit", 0
promptTxt   BYTE "Press a number key >> ", 0
wrongTxt    BYTE "Wrong key! Please press 0, 1, 2 or 3.", 0
blankTxt    BYTE "                                              ", 0

roundTxt    BYTE "ROUND ", 0
barTxt      BYTE "    |    ", 0
winTxt      BYTE "WIN ", 0
loseTxt     BYTE "    LOSE ", 0
drawTxt     BYTE "    DRAW ", 0

boxLine     BYTE "+==============================+", 0
winBox      BYTE "|   ***   Y O U   W I N   ***  |", 0
loseBox     BYTE "|   ...  Y O U   L O S E  ...  |", 0
drawBox     BYTE "|   ===    D  R  A  W    ===   |", 0

finalTop    BYTE "+==================================+", 0
finalTitle  BYTE "|         FINAL   RECORD           |", 0
totalTxt    BYTE "Total games : ", 0
fWinTxt     BYTE "Win         : ", 0
fLoseTxt    BYTE "Lose        : ", 0
fDrawTxt    BYTE "Draw        : ", 0
rateTxt     BYTE "Win rate    : ", 0
beatTxt     BYTE " Congratulations! You beat the computer! ", 0
lostTxt     BYTE "The computer wins this time... Try again!", 0
tieTxt      BYTE "       A perfect tie! Nobody wins!       ", 0
byeTxt      BYTE "Thank you for playing!", 0

; ----- 변수 -----
player      DWORD 0            ; 사용자 선택 (1 ~ 3)
computer    DWORD 0            ; 컴퓨터 선택 (1 ~ 3)
roundCount  DWORD 0            ; 지금까지 한 판 수
winCount    DWORD 0            ; 이긴 횟수
loseCount   DWORD 0            ; 진 횟수
drawCount   DWORD 0            ; 비긴 횟수

; ------------------------------------------------------------------
;  코드 영역
; ------------------------------------------------------------------
.code
main PROC
    call Randomize                  ; 난수 초기화

; ===== 한 판 시작 =====
GameLoop:
    call DrawScreen                 ; 게임 화면 전체 그리기

    mov  eax, white
    call SetTextColor
    mov  dh, 23                     ; 23번째 줄
    mov  dl, 14                     ; 14번째 칸
    mov  esi, OFFSET promptTxt
    call PrintAt                    ; "Press a number key >> "

    ; ----- 1단계 : 키 입력 & 검사 -----
    call ReadChar                   ; 키 하나 입력 -> AL (예: '2' 는 숫자 50)
    cmp  al, '0'
    je   GameOver                   ; '0' -> 게임 종료
    cmp  al, '1'
    jb   WrongKey                   ; '1'보다 작으면 잘못된 키
    cmp  al, '3'
    ja   WrongKey                   ; '3'보다 크면 잘못된 키
    call WriteChar                  ; 누른 키를 화면에 보여주기

    sub  al, '0'                    ; 문자 '2' -> 숫자 2 로 바꾸기 (ASCII 코드 - 48)
    movzx eax, al                   ; AL 값을 EAX 전체로 넓히기
    mov  player, eax                ; 사용자 선택 저장
    inc  roundCount                 ; 판 수 +1
    call DrawScore                  ; 점수판 갱신

    ; ----- 2단계 : 내 손 그리기 -----
    mov  eax, player                ; EAX = 그림 번호
    mov  ebx, 0                     ; EBX = 0 -> 왼쪽(나)
    call DrawHand

    ; ----- 3단계 : 컴퓨터 슬롯머신 애니메이션 -----
    ;  12번 동안 무작위 손을 빠르게 바꿔 그린다. 마지막에 나온 손이 컴퓨터의 선택!
    mov  ecx, 12                    ; 반복 횟수
Shuffle:
    mov  eax, 3
    call RandomRange                ; EAX = 0 ~ 2
    inc  eax                        ; EAX = 1 ~ 3
    mov  computer, eax              ; 컴퓨터 선택 저장
    mov  ebx, 1                     ; EBX = 1 -> 오른쪽(컴퓨터)
    call DrawHand
    mov  eax, 80
    call Delay                      ; 0.08초 멈춤 -> 애니메이션 효과
    loop Shuffle                    ; ECX - 1, 0이 아니면 반복

    ; ----- 4단계 : 승패 판정 -----
    ;  가위(1) > 보(3),  바위(2) > 가위(1),  보(3) > 바위(2)
    mov  eax, player
    mov  ebx, computer
    cmp  eax, ebx
    je   Draw                       ; 같으면 무승부

    cmp  eax, 1                     ; 내가 가위?
    jne  CheckRock
    cmp  ebx, 3                     ;   컴퓨터가 보면 승리
    je   Win
    jmp  Lose
CheckRock:
    cmp  eax, 2                     ; 내가 바위?
    jne  CheckPaper
    cmp  ebx, 1                     ;   컴퓨터가 가위면 승리
    je   Win
    jmp  Lose
CheckPaper:                         ; 나머지 = 내가 보
    cmp  ebx, 2                     ;   컴퓨터가 바위면 승리
    je   Win
    jmp  Lose

    ; ----- 5단계 : 결과 저장 -----
Win:
    inc  winCount
    mov  esi, OFFSET winBox         ; 보여줄 결과 글자
    mov  eax, lightGreen            ; 결과 색 : 연두
    jmp  ShowResult
Lose:
    inc  loseCount
    mov  esi, OFFSET loseBox
    mov  eax, lightRed              ; 결과 색 : 빨강
    jmp  ShowResult
Draw:
    inc  drawCount
    mov  esi, OFFSET drawBox
    mov  eax, yellow                ; 결과 색 : 노랑

    ; ----- 6단계 : 결과 보여주기 -----
ShowResult:
    call FlashResult                ; 결과 박스 깜빡이기
    call DrawScore                  ; 점수판 갱신

    mov  eax, lightGray
    call SetTextColor
    mov  dh, 23
    mov  dl, 14
    mov  esi, OFFSET blankTxt       ; 입력 줄 지우기
    call PrintAt
    call Gotoxy
    call WaitMsg                    ; 아무 키나 누르면 다음 판
    jmp  GameLoop

; ----- 잘못된 키 -----
WrongKey:
    mov  eax, lightRed
    call SetTextColor
    mov  dh, 23
    mov  dl, 14
    mov  esi, OFFSET wrongTxt
    call PrintAt
    mov  eax, 1000
    call Delay                      ; 1초 보여주고
    jmp  GameLoop                   ; 다시 입력

; ===== 게임 종료 =====
GameOver:
    call ShowFinal                  ; 최종 기록 화면
    exit
main ENDP

; ------------------------------------------------------------------
;  PrintAt : 원하는 위치에 문자열 출력
;  입력 : DH = 줄, DL = 칸, ESI = 문자열 주소
; ------------------------------------------------------------------
PrintAt PROC
    call Gotoxy                     ; 커서를 (DH, DL)로 이동
    push edx                        ; EDX 값 보관 (DH, DL이 들어 있음)
    mov  edx, esi
    call WriteString                ; 문자열 출력
    pop  edx                        ; EDX 값 복구
    ret
PrintAt ENDP

; ------------------------------------------------------------------
;  DrawBanner : 무지개색 타이틀 + 부제목
; ------------------------------------------------------------------
DrawBanner PROC
    push eax
    push ebx
    push ecx
    push edx
    push esi

    mov  esi, OFFSET banner         ; ESI = 배너 첫 줄 주소
    mov  ebx, OFFSET bannerColor    ; EBX = 색 배열 주소
    mov  dh, 1                      ; 1번째 줄부터
    mov  dl, 10                     ; 10번째 칸
    mov  ecx, 5                     ; 5줄 반복
BannerLoop:
    mov  eax, [ebx]                 ; 이번 줄의 색 꺼내기
    call SetTextColor
    call PrintAt                    ; 배너 한 줄 출력
    add  esi, BANNER_LINE           ; 다음 배너 줄로 (60바이트 뒤)
    add  ebx, 4                     ; 다음 색으로 (DWORD = 4바이트)
    inc  dh                         ; 다음 화면 줄로
    loop BannerLoop

    mov  eax, white
    call SetTextColor
    mov  dh, 6
    mov  dl, 13
    mov  esi, OFFSET subTitle
    call PrintAt

    pop  esi
    pop  edx
    pop  ecx
    pop  ebx
    pop  eax
    ret
DrawBanner ENDP

; ------------------------------------------------------------------
;  DrawScore : 점수판  "ROUND n | WIN n  LOSE n  DRAW n"
; ------------------------------------------------------------------
DrawScore PROC
    push eax
    push edx

    mov  dh, 8
    mov  dl, 19
    call Gotoxy

    mov  eax, white
    call SetTextColor
    mov  edx, OFFSET roundTxt
    call WriteString
    mov  eax, roundCount
    call WriteDec
    mov  edx, OFFSET barTxt
    call WriteString

    mov  eax, lightGreen
    call SetTextColor
    mov  edx, OFFSET winTxt
    call WriteString
    mov  eax, winCount
    call WriteDec

    mov  eax, lightRed
    call SetTextColor
    mov  edx, OFFSET loseTxt
    call WriteString
    mov  eax, loseCount
    call WriteDec

    mov  eax, yellow
    call SetTextColor
    mov  edx, OFFSET drawTxt
    call WriteString
    mov  eax, drawCount
    call WriteDec

    pop  edx
    pop  eax
    ret
DrawScore ENDP

; ------------------------------------------------------------------
;  DrawHand : 손 그림 그리기
;  입력 : EAX = 그림 번호 (0 = ?, 1 = 가위, 2 = 바위, 3 = 보)
;         EBX = 0 이면 왼쪽(나), 1 이면 오른쪽(컴퓨터)
; ------------------------------------------------------------------
DrawHand PROC
    push eax
    push ebx
    push ecx
    push edx
    push esi

    mov  ecx, ART_SIZE
    mul  ecx                        ; EAX = 번호 x 120 = 그림까지의 거리

    cmp  ebx, 0
    jne  ComputerSide
    mov  esi, OFFSET artQL          ; 나 : 왼쪽 그림 묶음의 시작
    add  esi, eax                   ;      + 거리 = 원하는 그림
    mov  dl, 8                      ;      8번째 칸에 그림
    mov  eax, lightCyan             ;      하늘색
    jmp  DrawIt
ComputerSide:
    mov  esi, OFFSET artQR          ; 컴퓨터 : 오른쪽 그림 묶음의 시작
    add  esi, eax
    mov  dl, 53                     ;      53번째 칸에 그림
    mov  eax, lightMagenta          ;      분홍색

DrawIt:
    call SetTextColor
    mov  dh, 11                     ; 11번째 줄부터
    mov  ecx, 6                     ; 6줄 반복
HandLoop:
    call PrintAt
    add  esi, ART_LINE              ; 다음 그림 줄로 (20바이트 뒤)
    inc  dh
    loop HandLoop

    pop  esi
    pop  edx
    pop  ecx
    pop  ebx
    pop  eax
    ret
DrawHand ENDP

; ------------------------------------------------------------------
;  DrawScreen : 게임 화면 전체 그리기
; ------------------------------------------------------------------
DrawScreen PROC
    push eax
    push ebx
    push edx
    push esi

    call Clrscr                     ; 화면 지우기
    call DrawBanner                 ; 타이틀
    call DrawScore                  ; 점수판

    mov  eax, white
    call SetTextColor
    mov  dh, 10
    mov  dl, 13
    mov  esi, OFFSET youLabel
    call PrintAt                    ; [  YOU  ]
    mov  dl, 56
    mov  esi, OFFSET comLabel
    call PrintAt                    ; [ COMPUTER ]

    mov  eax, 0                     ; 0 = "?" 그림
    mov  ebx, 0
    call DrawHand                   ; 왼쪽 ?
    mov  ebx, 1
    call DrawHand                   ; 오른쪽 ?

    mov  eax, yellow
    call SetTextColor
    mov  dh, 13
    mov  dl, 39
    mov  esi, OFFSET vsTxt
    call PrintAt                    ; 가운데 VS

    mov  eax, lightGray
    call SetTextColor
    mov  dh, 22
    mov  dl, 14
    mov  esi, OFFSET menuTxt
    call PrintAt                    ; 메뉴

    pop  esi
    pop  edx
    pop  ebx
    pop  eax
    ret
DrawScreen ENDP

; ------------------------------------------------------------------
;  DrawBox : 결과 박스 3줄 그리기 (색은 미리 정해둠)
;  입력 : ESI = 가운데 줄 문자열 주소
; ------------------------------------------------------------------
DrawBox PROC
    push edx
    push esi

    mov  dh, 18
    mov  dl, 24
    push esi                        ; 가운데 줄 주소 잠깐 보관
    mov  esi, OFFSET boxLine
    call PrintAt                    ; 윗줄  +=====+
    pop  esi
    inc  dh
    call PrintAt                    ; 가운데 |  YOU WIN  |
    inc  dh
    mov  esi, OFFSET boxLine
    call PrintAt                    ; 아랫줄 +=====+

    pop  esi
    pop  edx
    ret
DrawBox ENDP

; ------------------------------------------------------------------
;  FlashResult : 결과 박스를 4번 깜빡인 뒤 표시
;  입력 : ESI = 가운데 줄 문자열 주소, EAX = 색
; ------------------------------------------------------------------
FlashResult PROC
    push eax
    push ebx
    push ecx

    mov  ebx, eax                   ; 결과 색을 EBX에 보관
    mov  ecx, 4                     ; 4번 깜빡임
FlashLoop:
    mov  eax, ebx
    call SetTextColor               ; 결과 색으로
    call DrawBox
    mov  eax, 150
    call Delay
    mov  eax, gray
    call SetTextColor               ; 회색으로
    call DrawBox
    mov  eax, 150
    call Delay
    loop FlashLoop

    mov  eax, ebx
    call SetTextColor               ; 마지막은 결과 색으로 고정
    call DrawBox

    pop  ecx
    pop  ebx
    pop  eax
    ret
FlashResult ENDP

; ------------------------------------------------------------------
;  ShowFinal : 게임 종료 화면 (최종 기록 + 승률)
; ------------------------------------------------------------------
ShowFinal PROC
    call Clrscr
    call DrawBanner

    mov  eax, yellow
    call SetTextColor
    mov  dh, 8
    mov  dl, 22
    mov  esi, OFFSET finalTop
    call PrintAt
    inc  dh
    mov  esi, OFFSET finalTitle
    call PrintAt
    inc  dh
    mov  esi, OFFSET finalTop
    call PrintAt

    ; ----- 판 수 / 승 / 패 / 무 -----
    mov  dl, 28
    mov  eax, white
    call SetTextColor
    mov  dh, 12
    mov  esi, OFFSET totalTxt
    call PrintAt
    mov  eax, roundCount
    call WriteDec

    mov  eax, lightGreen
    call SetTextColor
    mov  dh, 13
    mov  esi, OFFSET fWinTxt
    call PrintAt
    mov  eax, winCount
    call WriteDec

    mov  eax, lightRed
    call SetTextColor
    mov  dh, 14
    mov  esi, OFFSET fLoseTxt
    call PrintAt
    mov  eax, loseCount
    call WriteDec

    mov  eax, yellow
    call SetTextColor
    mov  dh, 15
    mov  esi, OFFSET fDrawTxt
    call PrintAt
    mov  eax, drawCount
    call WriteDec

    ; ----- 승률 = 이긴 횟수 x 100 / 판 수 -----
    mov  eax, lightCyan
    call SetTextColor
    mov  dh, 16
    mov  esi, OFFSET rateTxt
    call PrintAt

    mov  eax, 0                     ; 한 판도 안 했으면 승률 0
    cmp  roundCount, 0
    je   PrintRate
    mov  eax, winCount
    mov  ebx, 100
    mul  ebx                        ; EAX = 이긴 횟수 x 100
    mov  ebx, roundCount
    div  ebx                        ; EAX = EAX / 판 수  (몫 = 승률)
PrintRate:
    call WriteDec
    mov  al, '%'
    call WriteChar

    mov  eax, yellow
    call SetTextColor
    mov  dh, 18
    mov  dl, 22
    mov  esi, OFFSET finalTop
    call PrintAt

    ; ----- 한마디 : 승 > 패 / 승 < 패 / 같음 -----
    mov  eax, winCount
    cmp  eax, loseCount
    ja   YouBeat
    jb   YouLost
    mov  eax, yellow
    mov  esi, OFFSET tieTxt
    jmp  PrintMessage
YouBeat:
    mov  eax, lightGreen
    mov  esi, OFFSET beatTxt
    jmp  PrintMessage
YouLost:
    mov  eax, lightRed
    mov  esi, OFFSET lostTxt
PrintMessage:
    call SetTextColor
    mov  dh, 20
    mov  dl, 19
    call PrintAt

    mov  eax, white
    call SetTextColor
    mov  dh, 22
    mov  dl, 29
    mov  esi, OFFSET byeTxt
    call PrintAt

    mov  eax, lightGray
    call SetTextColor
    mov  dh, 24
    mov  dl, 25
    call Gotoxy
    call WaitMsg                    ; 아무 키나 누르면 종료
    ret
ShowFinal ENDP

END main
