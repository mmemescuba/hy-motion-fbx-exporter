# Earth Unremembered — isolated motion lab

## Status
Source-reviewed, not GPU-tested. The official HY-Motion README lists 24 GiB for Lite and 26 GiB for Full. This exporter advertises lower VRAM but its CPU encoder explicitly loads Qwen3-8B in FP32 (roughly 30 GiB for weights alone). 6 GiB VRAM / 16 GiB RAM is NOT a validated configuration. Explicit Lite bypasses the auto model selection's 8 GiB minimum; it does not solve memory pressure. Do not use Full or force generation on the laptop.

## Windows
From a new clone of this branch, run:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\earth_lab\Start-Lab.ps1
```
Preflight only, no model downloads. If desired add -Install to create an isolated Python 3.11 environment and verify CUDA, FBX SDK and CLI. Package versions beyond torch and transformers range are not locked; pip freeze is recorded. Generation requires -Generate -Character C:\path\character.fbx and at least 40 GiB free RAM (conservative experimental guard, not a guarantee). The SDK must import successfully. No BVH export is implemented by this CLI; FBX is the supported target. Do not use --reinstall or uninstall.

## Next engineering experiment
Use a separate process for text encoding, test BF16 CPU or supported CPU quantization with Qwen3-8B, save only conditioning tensors and terminate encoder process before loading Lite motion model. Measure actual peak RSS and GPU memory. Do not substitute a smaller LLM without validating embedding dimensions and semantics. On 16 GiB, BF16 weights alone are still too large; quantized CPU encoding or externally generated embeddings would be needed. No claim that bitsandbytes CPU support works on this Windows configuration. Check model licenses before commercial distribution; exporter MIT does not grant rights to model weights.

## Motion candidates (English, one seed, 2–4 s)
| ID | Prompt | Contact targets |
|---|---|---|
| baseline | A standing person raises the right hand and lowers it. | planted feet |
| jacket | Both hands meet at the waist; left hand stays still while right hand rises along the center of the chest. | left hem, right zipper |
| trousers | Both hands reach to the hips, move upward together, then release. | waistband sides |
| cap | Right hand reaches above the forehead, rotates at the wrist, then lowers. | brim |
| boots | Seated person bends forward, reaches both hands toward one ankle, then straightens. | boot shaft |
These describe body motion only. HY-Motion does not model garment geometry, exact prop contact or reliable finger articulation. Use Control Rig and authored contact curves for final interaction.

## Retarget and QA
Import FBX into isolated Unreal content folder, use Mixamo source IK Rig and Lhany target IK Rig, align retarget poses and root/pelvis, map spine, clavicles, arms, legs, feet. Check scale and axis using baseline. Bake a duplicate animation, not the production skeleton. Add wrist/finger IK to garment-local sockets, use separate grab/release events and garment slider curves. Check first and third person.

Proposed acceptance targets (not measured): no NaN or missing curves, no visible clipping, planted foot drift <=2 cm per contact interval, palm-to-socket distance <=2 cm while grasping, no wrist flips or unsupported weight transfer, no root jumps. Inspect front/side/back and slow replay. FBX validator checks finite varying transform curves, not contact quality. Keep original FBX and log; reject failures, never overwrite production assets.
