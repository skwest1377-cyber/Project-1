# Pacific Rift · 웹 ALPHA 0.5.0 전선의 주파수

[게임 실행](https://pacific-rift.vercel.app) · [0.5.0 변경 사항](CHANGELOG_0.5.0.md)

웹 버전은 원본 Windows 배포판의 Godot 4.8 게임 데이터와 `web050/`의 터치 조작 코드를 사용합니다. 설정 오른쪽 위에서 자동, 키보드·마우스, 터치 중 하나를 고르면 브라우저에 저장됩니다. Windows 전용 FFmpeg와 로컬 음악 폴더 연동은 웹에서 지원하지 않습니다.

웹 빌드를 재생성하려면 저장소 루트에서 `python3 web050/build.py /경로/PacificRift_Play_0.5.0.zip`을 실행하세요. 원본 ZIP은 별도 보관합니다. 스크립트는 파일 해시를 검증하고 실행 파일에서 게임 데이터만 읽습니다. 변경된 `docs/`를 main에 올리면 Vercel이 게시합니다.

아래 자료와 `game/` 편집 프로젝트는 이전 0.4.0 버전입니다. 0.5.0 웹 빌드를 이 프로젝트로 덮어쓰지 마세요.

# Pacific Rift · ALPHA 0.4.0

Godot 4.8 stable, Windows x86-64. `game/project.godot`를 열어 F5로 실행합니다. 내보내기 템플릿을 설치하고 Windows Desktop을 선택하면 단일 EXE로 배포할 수 있습니다. 새 프로젝트 폴더에서 내보낼 때 출력 폴더를 먼저 만드세요.

### 데이터

- `scripts/equipment.gd`는 장비 22종과 능력치 계산을 관리합니다. 프로필의 부품 ID는 버전 4 전용입니다. 원정 중 장착은 기지 프리셋과 분리됩니다.
- `scripts/magazines.gd`는 탄창 고유 번호와 잔량 및 교체 완료 처리를 담당합니다. 현장 특성과 보상은 `expedition.gd`와 `depot.gd`, 플레이어와 적의 행동은 `battle.gd`에서 확인할 수 있습니다.
- `art/gear`에는 첨부 무장의 전투 시트와 장비 카드, 확대용 그림 및 메타데이터가 있습니다. 조준경 등 신규 부품의 개별 외형은 이번 범위에 포함되지 않습니다. 캐릭터 원본과 완성된 레이어는 `art/heroes`에 있습니다. 기존 `prepare_hero_layers.py`는 최초 영웅 레이어 생성용 참고 도구입니다.
- 브라보 배경 장비는 `traffic_bravo.gd`, 엄폐물은 `cover_art.gd`에 있습니다. 미국 지도는 `usa.gd`로 포함되어 있어 오프라인에서 동작합니다. 재생성할 경우에만 pyshp 3.x가 필요합니다. 프로젝트 상위 폴더에서 `python compile_us_map.py cb_2025_us_state_5m.zip`을 사용합니다.
- 제작에 제공된 캐릭터 및 장비 시트와 사운드는 개인 플레이 테스트용입니다. 라이선스 고지는 `game/fonts`에 있습니다.

### 테스트

아래 명령은 이 문서가 있는 폴더를 기준으로 합니다. Godot 콘솔 실행 파일을 `godot`으로 표기했습니다. 실제 저장 파일은 `user://campaign_v4.json`이며 검사용 저장 슬롯은 분리됩니다.

```powershell
godot --headless --path game --import
godot --headless --path game --script res://tests/save_check.gd
godot --headless --path game --script res://tests/expedition_check.gd
godot --headless --path game --script res://tests/field_check.gd
godot --headless --path game --script res://tests/ui_input_check.gd
godot --headless --path game --script res://tests/audio_check.gd
godot --headless --path game --script res://tests/battle_check.gd
godot --headless --path game --script res://tests/battle_check.gd -- --matrix --hikari
godot --headless --path game --script res://scripts/scenery_preview.gd
godot --path game --script res://tests/sprites_check.gd
godot --path game -- --verify
```

`--verify`는 검증 프로필을 초기화하고 전투와 메뉴를 자동으로 실행합니다. 렌더링이 켜진 상태에서는 `user://checks`에 화면과 검증 결과를 남깁니다. `tests/showcase.gd`는 별도 원정으로 만든 시연 영상용 스크립트입니다. Godot의 Movie Maker로 30FPS 녹화할 수 있습니다.
