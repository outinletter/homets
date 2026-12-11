# PROGRESS — Homets

> 새 세션에서 "PROGRESS.md 읽고 이어서 해줘" 라고 하면 이 파일부터 읽고 작업을 이어갑니다.
> **세션을 마칠 때마다 아래 '현재 상태 / 다음 할 일 / 최근 세션 로그'를 갱신하세요.**

_최초 생성: 2026-11-26 (자동 수집 정보 기반)_

## 프로젝트 개요
- **설명:** (한 줄 설명을 적어주세요)
- **유형:** iOS
- **경로:** `/Volumes/Data/Project/Homets`

## 현재 상태
- 빌드 37 iPhone 설치(2026-12-11). iCloud 동기화(기본 끔)·앱 바로가기·워치 무게 동기화·설정 목록 정렬 추가. 화면 동작은 기기 확인 필요.

## 다음 할 일
- [ ] App Store Connect 인앱 상품 가격 $0.99 확인 (com.addvalue.homets.unlimited.v1)
- [ ] 제출 전 개인정보 처리방침에 iCloud 동기화 반영 확인 (privacy-policy/homets.html)

## 주의사항 / 결정된 사항
- iCloud는 NSUbiquitousKeyValueStore(zlib, 1MB 한도). 세트 삭제는 반드시 markDeleted로 기록해야 되살아나지 않는다.

## 최근 세션 로그
<!-- 최신이 위로. 형식: YYYY-MM-DD — 한 일 / 남은 일 -->
- 2026-12-11 — 빌드 37: iCloud·바로가기·워치 무게·설정 정렬, 설치 / 가격 변경·기기 확인
- 2026-11-26 — PROGRESS.md 생성
