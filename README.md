# Pacific Rift · ALPHA 0.9.0

[웹 실행](https://pacific-rift.vercel.app) · `docs/`는 0.9.0 Web 빌드, `game/`은 0.9.0 Godot 프로젝트입니다.

Godot 4.8 stable · WebGL 2 · Windows x86-64

[0.9.0 변경 내역](CHANGELOG_0.9.0.md) · [플레이 가이드](플레이가이드.md)

브라우저에서는 키보드와 마우스를 사용하세요. 저장 데이터는 브라우저별로 관리됩니다. Windows용 음악 변환기는 웹 빌드에 포함되지 않습니다.

웹 빌드를 갱신하려면 Web 내보내기 템플릿을 설치한 뒤 저장소 루트에서 다음 명령을 실행하세요. Vercel은 `docs/` 폴더를 배포합니다.

```sh
godot --headless --path game --import
godot --headless --path game --export-release Web ../docs/index.html
```

## 개발 실행

프로젝트는 `game/project.godot`입니다. Godot 프로젝트 관리자에서 가져온 뒤 F5를 누릅니다. 캠페인 식별자와 저장 버전 4를 유지하므로 실제 게임과 개발 실행은 같은 기본 저장 위치를 사용합니다. 테스트에는 별도 APPDATA 폴더를 사용하세요.

- `actors.gd`의 대원 렌더러는 `hero_parts.gd`와 `hero_art.gd`에서 120×96 도트 시트를 조립합니다. 기준점은 (60, 90)입니다. 기존 장비 그림과 원본 의상 마스크를 함께 두어야 합니다.
- `menu_ui.gd`, `menu_symbols.gd`와 `actor_preview.gd`는 설정, 메뉴 카드와 외형 미리보기를 그립니다.
- `soundtrack_ui.gd`에서 보관함과 곡 배정표를 제어합니다. `music_library.gd`는 파일 경로와 29개 구간을 별도 파일에 보관합니다. 0은 메인 공용, 2n−1은 섹터 n의 전투, 2n은 보스전입니다. `music_decoder.gd`가 로컬에서 변환하고 `soundtrack.gd`가 믹스와 곡 전환을 관리합니다.
- `radio.gd`에서 전투 UI를 제어합니다. `battle.gd`에서 라디오가 열릴 때만 월드 경과 시간을 0.25배로 처리합니다.
- `compile_us_map.py`는 기존 미국 지도를 다시 생성할 때 사용하는 선택 도구입니다. 실행과 내보내기에는 필요하지 않습니다.

## 0.9.0 지상 장비 패치

- `game/art/ground/Armor_near.png`의 군용 13종과 `Police_near.png`의 경찰·SWAT 5종을 엄폐 차량으로 사용합니다. `vehicle_art.gd`가 좌우 프레임을 1대1 크기로 그립니다. 배경 주행에는 원경, 배경에 정차한 군용 차량에는 중경 프레임을 씁니다. 플레이용 빌드에서 이전 정면 축소 시트는 제외합니다.
- `vehicle_layout.gd`는 원정 시드로 주차 자리를 정합니다. 전체 그림 사이에 최소 322픽셀을 남기고 임무·보급·탈출 지점과 워싱턴 D.C. 호위 구간을 비웁니다. 차량 주변의 작은 엄폐물도 정리합니다. 저장 형식은 유지하며, 기존 원정을 불러오면 해당 시드에 새 배치를 적용합니다.
- `combat_field.gd`는 차체의 바닥 면적을 양방향 이동, 대시, 점프, 적 이동과 넉백에 공통 적용합니다. 발 중심을 기준으로 가로 13픽셀, 깊이 6픽셀의 여유를 둡니다. 구간의 첫 충돌 시점에서 막힌 축만 멈추므로 모서리에서 사선으로 이동할 수 있습니다. 이전 저장 위치가 차체 안에 있을 때는 가장 가까운 유효 경계에서 시작합니다.
- 차체 양 끝 23픽셀 이내, 깊이 차 15픽셀 이내에서는 자동 엄폐합니다. 측면에서는 깊이 차 32픽셀 이내에서 웅크릴 때 엄폐합니다. `detour`는 동료 AI와 지상 악마가 가까운 차량을 먼저 우회하도록 안내합니다. 비행형 악마는 공중으로 이동합니다.
- `battle.gd`와 `combat_field.gd`는 사격과 레이저의 화면상 방향을 유지하며 차체의 가로 범위, 높이, 깊이와 동시에 겹치는 첫 접촉점을 찾습니다. 같은 측면을 따라가는 탄과 차체 반대편을 겨눈 탄을 구분합니다. 심령술사 구체는 프레임마다 이동한 구간에서 차체와 대원 중 먼저 닿은 쪽에 충돌합니다. 대원의 엄폐 상태가 구체의 경로에 영향을 주지 않습니다.
- `traffic_bravo.gd`는 원정 시드로 구역별 차량과 지원 차량을 섞습니다. 3~5대로 이뤄진 대열은 오른쪽으로 이동하며 마지막 차가 나간 뒤 6.5~13.5초를 기다립니다. 주행 위치, 간격, 순서와 대열 속도는 매회 다시 정합니다. 차체·바퀴·경광등에 같은 위치를 적용하고 생성한 메시를 재사용합니다. 전투 난수와 주행 난수는 분리합니다.
- 게임 실행에 원본 ZIP은 필요하지 않습니다. 군용 시트를 교체할 때만 `python compile_ground.py Pacific_Rift_Ground_V2.zip`을 사용하세요. 경찰·SWAT 시트는 `tests/police_art.gd`로 다시 만들 수 있습니다.

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/ground_check.gd
godot --headless --path game --script res://tests/convoy_check.gd
godot --headless --path game --script res://tests/ground_sheet.gd
```

`ground_check.gd`는 11개 구역의 3,300가지 배치와 18종의 차량 충돌·사격·엄폐, 웅크리기 직전과 직후의 투사체, 두 대원의 합류 및 넘기 제한을 검사합니다. `convoy_check.gd`는 11개 구역에서 서로 다른 원정 두 개씩을 4분간 모의 실행합니다. 오른쪽 이동, 대열 간 휴지기, 차종 구성과 간격, 시점 이동 중의 애니메이션을 검사합니다. `ground_demo.gd`와 `convoy_demo.gd`는 임시 프로필과 고정된 원정 시드를 사용합니다. 별도 테스트 환경에서 실행하세요. 이전 0.9.0 원정 저장본을 복사해 테스트 폴더의 `PacificRift/checks/previous090.json`에 두고 실행 파일 뒤에 `-- --verify --resume-fixture`를 붙이면 통합 검사에 저장본 재개가 포함됩니다.

## 0.9.0 전투와 조준

- `battle.gd`에서 P226의 좌클릭 누름 횟수를 처리합니다. `sights.gd`에서 조준 표시와 ACOG 집중 배율을 정의합니다. `training.gd`의 예비 탄창 지급은 훈련실의 별도 보급 입력으로만 진행합니다.
- `mod_profiles.gd`에서 드럼탄창과 P226 소음기의 도트 모양을 재정의합니다. `equipment.gd`의 19번은 삭제된 P226 소염기 자리입니다. 0.8.0 저장본을 읽을 때 뒤에 오는 20·21번의 의미를 유지하기 위해 번호를 비워 둡니다.
- 소음기 효과음 6개가 포함되어 있습니다. 음원을 다시 만들려면 Python에 NumPy를 설치하고 루트에서 `python compile_suppressed.py`를 실행한 뒤 프로젝트를 다시 가져오세요.
- `gunplay_check.gd`는 클릭, 탄창 고갈, 부품 보정, 저장 호환, 광학 효과를 검사합니다. `aim_check.gd`는 상하 조준과 무장 동작에서 양팔과 총기의 위치를 확인합니다.

- `scope_zoom`은 배율의 100배인 정수로 저장합니다. 100부터 135까지이며 기존 저장본은 135를 사용합니다. `training_ui.gd`의 `kit`이 훈련용 모딩과 원정 저장 데이터를 분리합니다. `radio.gd`는 현재 화면에 따라 기지와 전투의 라디오 상태를 구분합니다.
- `controls_check.gd`는 실제 메뉴 입력으로 배율과 음량 저장, 기지 라디오, 모의 전투 세 모드의 부품 변경과 탄창 지정, 훈련 종료 시 캠페인 상태를 검사합니다.

## 부착물과 기지

- `attachments.gd`는 `equipment.gd`의 저장 ID를 그림 레이어에 연결합니다. `attachment_layers.gd`의 피벗과 합성 순서를 사용하고, 전투에서는 실제 탄창과 장전 단계를 반영합니다. 왼쪽 원화는 대원 전체를 반전하기 전에 한 번 정렬합니다.
- `game/art/mods`에는 실행에 필요한 PNG가 모두 들어 있습니다. 원본 ZIP에서 다시 가져올 때만 `python compile_attachments.py Pacific_Rift_Attachments.zip`을 실행합니다. 원본의 World, Inventory 폴더가 있는 디렉터리를 `attachments_check.gd` 실행 명령 뒤에 `-- "원본 폴더 경로"`로 전달하면 완성 예시와 픽셀 단위로 대조합니다.
- `base_field.gd`는 전투 코드를 상속해 바닥 이동, 엄폐와 동료 대형을 처리합니다. 시설 이용은 사수 키 또는 Enter로 작동합니다. `range_gate.gd`는 벽 원근, 통행 한계와 자동문을 함께 처리합니다.
- `outpost_check.gd`는 기지 이동, 시설 접근과 장비 반영을 검사합니다. `seam_check.gd`는 하단 조준과 대기 동작의 팔, 망토와 허벅지를 검사합니다.

## 합동 훈련

- `main.gd`의 7번째 시설은 `training_ui.gd`에서 여는 훈련실입니다. `range_room.gd`에서 훈련동을 그립니다. `training.gd`는 본편 전투의 이동과 명중 판정을 상속합니다. 훈련 전용 원정 복사본에서만 동작하며 보상과 체크포인트 신호는 연결하지 않습니다.
- `formation.gd`에서 합류 중 위치와 목표를 관리합니다. `garment_motion.gd`는 옷의 상대 변위를 계산합니다. 화면용 상태는 캠페인에 저장되지 않습니다.
- `training_check.gd`는 입력, 튜토리얼, 자유 훈련, 도전과 저장 격리를 확인합니다. `formation_check.gd`는 30·60·120FPS에서 대형, 위치 명령, 조준 반전과 착지를 확인합니다. `uniform_check.gd`는 흉갑의 높이를 다섯 단계로 바꿔 연결 상태를 검사합니다.

## 전투 좌표와 스프라이트

- 전투 평면의 위치는 `x`와 `depth`입니다. `y`는 점프와 비행에만 사용합니다. 투영은 `_at()`, 그림자는 `_foot()`, 근접 거리는 `_dist()`를 사용합니다. 깊이 범위는 −60에서 +46까지이고 발 기준선은 284입니다.
- `battlefield.gd`는 14개 섹터의 바닥과 길 안내를 그립니다. 적, 엄폐물, 보급지, 두 대원은 발 위치를 기준으로 정렬합니다. `combat_fx.gd`는 전투와 별도의 난수열로 화면 효과를 그립니다.
- `hero_parts.gd`에서 원본 의상을 분리하고 `hero_art.gd`에서 팔과 하체를 조립합니다. `continuity_check.gd`가 투명도 마스크를 따라가며 분리된 조각과 허리의 불연속을 검사합니다. `depth_check.gd`는 실제 키 이벤트로 이동과 엄폐를 검증합니다.

- `actors.gd`는 움직임을 바라보는 방향 기준으로 양자화합니다. `hero_art.gd`의 `_stride_leg`는 일반·낮은 걸음을 12단계로 만들고 `_kneel`은 무릎과 발을 고정한 채 골반과 조끼의 높이를 바꿉니다. `direction_check.gd`는 방향별 하체의 독립성, 연결성, 발 위치와 엄폐 시 허벅지를 검사합니다.
- `assault.gd`는 악마의 이동 경로와 공격 범위를 정의합니다. `battle.gd`에서 월드 좌표로 판정하고 `attack_art.gd`에서 지면에 투영합니다. `assault_check.gd`는 이동과 도약 중 재개, 타원 안과 밖의 판정, 예고 좌표 고정을 검사합니다.

## 테스트와 내보내기

아래 PowerShell 명령은 이 README가 있는 디렉터리에서 실행합니다. `godot`은 Godot 4.8 콘솔 실행 파일을 가리킵니다. 스프라이트 테스트에 필요한 화면 출력은 마지막 두 렌더링 명령에서 확인합니다.

```powershell
$env:APPDATA = Join-Path $PWD "qa/profile"
$env:LOCALAPPDATA = Join-Path $PWD "qa/local"
New-Item -ItemType Directory -Force -Path $env:APPDATA, $env:LOCALAPPDATA, "out" | Out-Null
godot --headless --path game --import
foreach ($suite in @("controls_check","gunplay_check","aim_check","attachments_check","seam_check","outpost_check","training_check","formation_check","uniform_check","direction_check","assault_check","depth_check","continuity_check","fx_check","save_check","menu_check","ui_input_check","sprites_check","expedition_check","field_check","audio_check","music_decode_check","soundtrack_check","frequency_check")) {
    godot --headless --path game --script "res://tests/$suite.gd"
    if ($LASTEXITCODE -ne 0) { throw $suite }
}
godot --headless --path game --script res://tests/battle_check.gd -- --matrix
godot --headless --path game --script res://tests/battle_check.gd -- --matrix --hikari
godot --headless --path game --script res://tests/uniform_check.gd -- "$PWD/out/Uniform_0.9.0.png"
godot --headless --path game --script res://tests/direction_check.gd -- "$PWD/out/Directions_0.9.0.png" --board
godot --path game --script res://tests/sprites_check.gd -- "$PWD/out/Motions_0.9.0.png"
godot --path game --script res://tests/fx_check.gd -- --sheet
godot --path game -- --verify
godot --headless --path game --export-release "Windows Desktop" "$PWD/out/PacificRift_0.9.0.exe"
Copy-Item -Recurse -LiteralPath tools, Licenses -Destination out
```

`--verify`는 자체 검사 프로필로 14개 섹터를 진행합니다. 음악 재생은 이 모드에서 비활성화됩니다. 실제 파일과 라디오는 `frequency_check.gd`, 음향은 `audio_check.gd`, 형식과 전환은 `music_decode_check.gd`와 `soundtrack_check.gd`를 사용합니다. 과거 0.4.0 저장본 복사본을 테스트 프로필의 PacificRift/old_test_040.json에 두면 진행 중인 원정 재개도 확인합니다.

동영상은 Godot Movie Maker에서 `--fixed-fps 30 --write-movie <절대경로.avi> --script res://tests/showcase.gd`로 렌더링할 수 있습니다.

## 배포 구성

Windows 내보내기 템플릿을 설치하고 실행 파일과 같은 경로에 tools와 Licenses 폴더를 둡니다. 실행 시 외부 프로그램을 설치하거나 네트워크에 연결하지 않습니다. 신규 플레이어용 저장 파일, 외부 음악, 변환 캐시, 구버전 대원 그림은 소스 패키지에 넣지 않았습니다. FFmpeg 실행 파일과 소스 배포본, 빌드 정보, 라이선스, 고지는 tools 폴더에 있습니다. 게임에 제공된 그림과 사운드는 개인 플레이 테스트용입니다.
