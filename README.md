# An independent build of OpenAI's Lean proof of Schanuel's conjecture

On 12 December 2026 OpenAI published a paper and a Lean proof of
[Schanuel's conjecture](https://github.com/openai/math/tree/main/preprints/Schanuels-conjecture-December-11-2026)
in [openai/math](https://github.com/openai/math). This repository records one build of that proof, run outside
OpenAI on 12–13 December 2026: the scripts, the full logs, the memory curves and hashes of every input and output.
It also contains the file that joins their theorem to Diaz's conjecture.

The proof is OpenAI's. Nothing here reviews the mathematics of their paper.

## Result

| Check | Outcome |
|---|---|
| Source | `openai/math` commit `0a7d702ba75db81ba09de7600adeefcd637588c1`, Lean `v4.34.1` |
| Files built | the 5,984 files under `OAI/` that `OAI.NumberTheory.Transcendence.Schanuel` imports, 1.41 million lines |
| Same sources | each one has the same git blob hash as in the commit: 5,984 identical, 0 different ([`manifests/built-blobs.txt`](manifests/built-blobs.txt), [`manifests/commit-blobs.txt`](manifests/commit-blobs.txt)) |
| Same dependencies | Mathlib `d13f23b` and its 8 dependencies, at the revisions in OpenAI's `lake-manifest.json` ([`manifests/lake-manifest.json`](manifests/lake-manifest.json)) |
| `lake build OAI.NumberTheory.Transcendence.Schanuel` | return code 0, 0 errors, 0 `sorry` |
| Axioms of `OAI.NumberTheory.Transcendence.schanuel` | `[propext, Classical.choice, Quot.sound]` |
| [`lean/Join.lean`](lean/Join.lean) | compiles; `diaz_conjecture` depends on `[propext, Classical.choice, Quot.sound]` |
| Source scan of the 5,984 files | no `axiom` declarations, `sorryAx`, `native_decide`, `implemented_by`, `@[extern]` or `debug.skipKernelTC` |

The theorem as Lean prints it ([`logs/pod/join.log`](logs/pod/join.log)):

```lean
OAI.NumberTheory.Transcendence.schanuel : ∀ (n : ℕ) (z : Fin n → ℂ),
  LinearIndependent ℚ z → ↑n ≤ Algebra.trdeg ℚ ↥(IntermediateField.adjoin ℚ (Set.range z ∪ Set.range (Complex.exp ∘ z)))
```

This is Schanuel's conjecture: if z₁, …, zₙ are linearly independent over ℚ, then ℚ(z₁, …, zₙ, e^{z₁}, …, e^{zₙ})
has transcendence degree at least n.

## The join to Diaz's conjecture

[`lean/Join.lean`](lean/Join.lean) imports Mathlib and OAI's theorem, and contains a self-contained copy of
`Diaz.diaz_of_schanuel` from [diaz-modulus-lean](https://github.com/carlok/diaz-modulus-lean) (about 190 lines).
Its last theorem uses only Mathlib's vocabulary:

```lean
theorem diaz_conjecture (u : ℂ) (hu : u ≠ 0) (h : IsAlgebraic ℚ ((‖u‖ : ℝ) : ℂ)) :
    Transcendental ℚ (Complex.exp u) :=
  Diaz.diaz_of_schanuel (fun n z hz => OAI.NumberTheory.Transcendence.schanuel n z hz) u hu h
```

This is Diaz's conjecture (2004): a non-zero logarithm of an algebraic number never has algebraic modulus.

## What a build proves, and what it doesn't

The build shows that Lean 4.34.1's kernel accepted every declaration in those files. It also shows that the two
theorems above depend on no axioms beyond Lean's standard three. It does **not** show:

- that the paper is correct as mathematics, or that the Lean development formalizes it faithfully beyond its main
  statement. We read the statement. We did not read the 1.41 million lines;
- that Lean's kernel, or the compiler that produced it, has no bugs. We did not re-check the build with an
  independent kernel such as `lean4checker` or nanoda, because the `.olean` files total many gigabytes. Their
  SHA-256 hashes are in [`manifests/oai-oleans.sha256`](manifests/oai-oleans.sha256) for anyone who wants to compare.

## How it was run

1. **Fetch** ([`scripts/laptop/fetch.sh`](scripts/laptop/fetch.sh)). A sparse checkout of the commit, limited to
   the import closure in [`manifests/closure.txt`](manifests/closure.txt). The Lake project
   ([`scripts/laptop/lakefile.toml`](scripts/laptop/lakefile.toml)) requires only Mathlib, at OpenAI's revision.
   Mathlib comes from its own cache. This step had network access and ran no OpenAI code.
2. **Laptop** (12–13 December, Apple silicon, 11 cores, a podman VM with 32 GB). The build ran in a container
   with `--network none`. 5,922 modules built with no errors. The rest were killed when they ran out of memory
   (exit code 137). Logs: [`logs/laptop/`](logs/laptop).
3. **Rented server, first pass** (13 December, RunPod, AMD EPYC 7763, 32 vCPU, 128 GB). The laptop's build
   directory moved over unchanged: Lake accepted the aarch64 `.olean` files on x86_64 and rebuilt nothing it had
   already built. 37 more modules built. Two heavy modules were killed when they ran in parallel.
   [`scripts/pod/pod_run.sh`](scripts/pod/pod_run.sh), [`scripts/pod/pod_run2.sh`](scripts/pod/pod_run2.sh).
4. **Second server** (same volume, 32 vCPU, 256 GB). `Deep/Absolute/PPOmegaAction` alone took 6,116 s, with a
   peak of 177 GB. It is a 105-line file. Then the remaining 23 modules built (1,554 s), then `Join.lean`.
   [`scripts/pod/pod_run3.sh`](scripts/pod/pod_run3.sh), log [`logs/pod/pod3.log`](logs/pod/pod3.log), memory curve
   [`logs/pod/mem3.log`](logs/pod/mem3.log).

The largest memory peaks were `PPOmegaAction` at 177 GB and `Deep/Absolute/PPProjective` at about 125 GB (116 GiB).
Several others needed 30–50 GB. Toolchain and hardware: [`manifests/versions.txt`](manifests/versions.txt),
[`manifests/hardware.txt`](manifests/hardware.txt).

## Reproducing it

You need about 200 GB of RAM for one module, and 30–50 GB for several others. Then:

```bash
bash scripts/laptop/fetch.sh            # inside a container with /in (closure.txt, lakefile.toml) and /work
cd /work/trial && LEAN_NUM_THREADS=2 lake build OAI.NumberTheory.Transcendence.Schanuel
lake env lean /path/to/lean/Join.lean
```

To check sources only, without building anything: `git hash-object` each file and compare it with
[`manifests/commit-blobs.txt`](manifests/commit-blobs.txt).

## Who did this

The build, the scripts and this write-up were done by Claude agents (Anthropic), working through Claude Code for
[Carlo Perassi](https://github.com/carlok), who paid for the servers. The Diaz half of the join comes from
[diaz-modulus-lean](https://github.com/carlok/diaz-modulus-lean). Its page
[After Schanuel](https://github.com/carlok/diaz-modulus-lean/blob/master/docs/after-schanuel.md) lists the
consequences we drew.

## Licence

Scripts, `Join.lean` and documentation: Apache-2.0 ([`LICENSE`](LICENSE)). The logs quote file names and Lean output
from `openai/math`, which is also Apache-2.0.
