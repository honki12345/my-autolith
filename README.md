# my-autolith

Autolith 0.81.2용 개인 설정과 네이티브 Emacs 클라이언트. GUI와 터미널 Emacs에서 같은 로컬 World의 채널에 접속한다.

## 설치

Autolith와 Emacs 30.1 이상을 설치하고 로컬 World를 시작한 다음 실행한다.

```sh
git clone https://github.com/honki12345/my-autolith.git
cd my-autolith
./scripts/install.sh
```

출력된 `(load ...)`를 Doom의 `config.el`에 추가한다. Emacs에서 `M-x autolith-dashboard`를 실행하거나 터미널에서 `~/.local/bin/al-chat`을 실행한다. [키와 사용법](emacs/autolith.el/README.org)

루프 스킬도 연결하려면 `WORKSPACE=/프로젝트/절대경로 ./scripts/install.sh`로 실행한다. 기존 파일이 있으면 경로를 확인한 뒤 직접 병합한다.

## 선택 적용

- `config/preferences.sexp`: TUI 표시와 모델 설정 예시. Autolith를 종료하고 `~/.config/autolith/preferences.sexp`와 비교해 필요한 항목만 반영한다.
- `core/reconstruct.lisp`: ChatGPT의 GPT-6.3 Astra 컨텍스트 창을 로컬에서 872,000으로 계산하는 개인 이미지 수정 기록. 모델 한도와 버전을 먼저 확인한다. Autolith에서 `:tracked` 원본과 설치된 정의를 대조하고 변경된 `defun`을 `self.define`으로 적용한 뒤 검증하고 `self.commit`으로 저장한다. 설치 스크립트에서는 적용하지 않는다.
- `procedures.lisp`: 루프 판정, 작업 정리, TUI 폭 계산용 Common Lisp 함수 세 개. SBCL에서 `(load "procedures.lisp")`로 읽는다.

## 검증

```sh
make -C emacs/autolith.el test   # 오프라인
make -C emacs/autolith.el check  # 로컬 World 조회 포함
```
