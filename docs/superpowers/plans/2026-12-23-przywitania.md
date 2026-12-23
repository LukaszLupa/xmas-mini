# Przywitania Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Mikołaj albo elf wita dziecko przy starcie gry i powrocie do menu.
**Architecture:** 6 gotowych plików MP3; `Sound.greet()` losuje i gra, wywoływane z `ChristmasGame.showMap()`.
**Tech Stack:** Flutter, Flame, audioplayers, ElevenLabs MCP (`eleven_v4`).
**Spec:** docs/superpowers/specs/2026-12-23-przywitania-design.md

## Global Constraints
- Bez nowych zależności i bez wywołań sieciowych w grze.

## Review Focus
- Start gry, zanim dźwięk się załaduje: przywitanie i tak słychać.
- Wyciszenie w trakcie przywitania: milknie od razu.
- Minimalizacja w trakcie ładowania: nic nie gra w tle.

### Task 1: Nagrania
**Files:** Create `assets/voices/{santa,elf}_{1,2,3}.mp3`; Modify `pubspec.yaml` (assets: `assets/voices/`).
- [ ] Wygenerować 6 kwestii ze specu, po 2 wersje, i pobrać.
- [ ] Sprawdzić: `ffprobe` pokazuje 6 plików o długości 0,4-4 s.

### Task 2: Odtwarzanie
**Files:** Modify `lib/sound.dart`, `lib/game.dart`, `README.md`; Test `test/game_test.dart`.
**Interfaces:** `enum Character { santa, elf }` z polem `String voiceId`; `Sound.greet()`, `Sound.stopGreeting()`, `Sound.onGreet(String asset)`.
- [ ] Test `greets on start and on every return to the menu`: start → 1 wywołanie; otwarcie poziomu → nadal 1; `showMap()` → 2; po wyciszeniu dźwięków `showMap()` → nadal 2. Każda nazwa pasuje do `voices/(santa|elf)_[123].mp3` i plik istnieje.
- [ ] `flutter test --plain-name greets` — FAIL.
- [ ] Zaimplementować; `stopGreeting()` przy wyciszeniu i zejściu z ekranu.
- [ ] `flutter test` — nowy test PASS, brak nowych błędów.
