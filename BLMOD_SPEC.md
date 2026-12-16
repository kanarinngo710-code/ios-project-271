
# BedrockMC Launcher - BLMOD Specification

## 1. Overview
BLMOD is the original package format used by BedrockMC Launcher.

## 2. File Extension
.blmod

## 3. Format
JSON encoded as UTF-8.

## 4. Package Structure

- format: Must be "bedrockmc.blmod"
- formatVersion: Specification version
- id: Unique package identifier
- name: Package name
- version: Package version
- author: Creator name
- description: Package description
- payloads: Array of included files

## 5. Payload

Each payload contains:
- fileName: Original file name
- base64: Base64-encoded file data

Supported payload extensions:
- .mcpack
- .mcaddon
- .mcworld

## 6. Version
Current specification version: 1
