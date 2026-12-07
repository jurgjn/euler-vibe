---
name: data-adhd
description: Parallel divergent ideation for high-throughput biology (omics, proteomics, sequencing, CRISPR/DMS screens, imaging, proteome-scale structure). Spawns isolated branches under different frames (reviewer 2, artifact hunter, natural experiment, particle physicist, neutralist, public-data speedrunner), then scores ideas for novelty, viability, fit and testability, flags HT-biology traps (confounding by abundance, batch, circular benchmarks, leakage, double dipping) and deepens the top survivors into a kill test, a positive control and a first step. Use on /data-adhd, or for open-ended analysis design, hit prioritisation, hypotheses from a hit list, benchmark design, screen design, or a strange signal with no known cause. Skip for running a standard pipeline, tool lookups, known bugs, or closed phrasing ("quick", "standard", "canonical", "just"). Full pre-flight gate is in the skill body.
license: MIT
---

# Data-ADHD

The adhd skill for high-throughput biological data. It runs like a
high-throughput assay: many isolated, barcoded branches in parallel, then
hit calling, then validation of the few hits that survive.

High-throughput biology has its own version of the textbook answer:
normalise, run the default test, threshold at 5% FDR, run GO enrichment,
write the story around the top terms. That pipeline is competent and
forgettable, and its hits are often the most abundant, most studied, or
most batch-confounded features in the data. The interesting analyses live
past it. This skill makes the model go there, and then makes it check
that what it found there is not an artefact.

## Pre-flight (run before Phase 0)

This skill is expensive: about 9 Agent calls, 1 to 2 minutes, 5 to 10x a
single answer. Do not pay that cost when a direct answer is better.

**Step 1. Explicit invocation check.**

If the user typed `/data-adhd` or explicitly asked to use this skill, skip
the rest of this section and go to Phase 0. The user opted in.

**Step 2. Self-judge (only if Step 1 did not match).**

Answer three questions. If any answer is no, abort.

1. **Open-ended?** Would two experienced computational biologists give
   different answers? "How do I run DESeq2 on this" has one answer; "how do
   I find the functional phosphosites in this dataset" has many.
2. **High-stakes?** Is the obvious answer costly if wrong? Months of
   follow-up wet-lab work, a central claim of a paper, a resource other
   people will build on, a screen design that cannot be rerun = yes. A
   one-off exploratory plot = no.
3. **Open phrasing?** Did the user avoid "quick", "standard", "canonical",
   "textbook", "just", "one-liner"? If not, they want the direct answer.

If any check fails, answer directly. Optionally add one sentence: *"For a
wider exploration under parallel frames with trap detection, run
`/data-adhd <your problem>`."*

## Phase 0 — Sample sheet

Every branch needs the same concrete context, and branches cannot ask
questions. Before diverging, write a short sample sheet (5 to 10 lines)
from what the user said and what is visible in the working directory
(READMEs, notebooks, file names, column headers). Do not spend more than a
few tool calls on this.

- **Question:** the biological question, in one sentence. Note any reframe.
- **Data:** assay, organism or system, units measured (genes, peptides,
  sites, residues, cells, structures), rough size (n samples × p features),
  design (conditions, replicates, time points, batches).
- **Known confounders:** what the field already knows biases this assay
  (detectability, depth, plate, run order, cell cycle, purity, ...).
- **Already tried:** what the user has done and what it gave.
- **Resources:** data and compute at hand, whether wet-lab follow-up is
  possible, time horizon.

Ask the user only if the question itself is ambiguous. Otherwise mark
unknown lines "unknown" and proceed.

## Phase 1 — Diverge (no critic)

1. Pick 5 frames from the table below (6 for high stakes), following the
   picking rules.

2. Spawn the Agent calls **in parallel, in one message**, one per frame.
   Each Agent gets only:
   - the sample sheet
   - the chosen frame's vantage prompt
   - the instruction below

   > You are in DIVERGENT mode. You are a generator, not a critic.
   > Generate 6 short, distinct ideas under this frame. Each idea is one
   > sentence and names something concrete: a comparison, a dataset, a
   > control, a model, a readout, or an experiment. Do not evaluate, rank,
   > or hedge. Work from the brief; do not run tools. The first three
   > answers a competent bioinformatician would give (the standard
   > pipeline, the default test, "then run GO enrichment") are banned.
   > Push past them into the awkward middle.
   > Output a JSON array only. No prose before or after.
   > `[{"text": "...", "rationale": "..."}, ...]`

3. **Critical invariant.** Branches must be parallel and isolated. Do not
   serialise them, and do not pass one branch's output to another.
   Branches that see each other anchor each other, and the method
   collapses into one wider thought. This is the same reason replicates
   must be independent.

## Phase 2 — Hit calling (critic on)

Do this in the main context once all branches have returned.

1. **Score.** Rate each idea 0 to 10 on four axes:
   - **N, novelty:** distance from the standard pipeline and from what the
     field has already published.
   - **V, viability:** doable with the data, compute and time in the
     sample sheet.
   - **F, fit:** answers the stated question.
   - **T, testability:** a clean analysis or experiment exists whose
     result could kill the idea. An idea that only ever produces a
     story scores low.

   Weighted score = 0.30 N + 0.30 V + 0.20 F + 0.20 T.

2. **Flag traps.** An idea that looks attractive but fails for a known
   reason is a trap. Flag it with the trap type from the catalogue below
   and a one-line reason specific to this problem.

3. **Cluster.** Group ideas into 3 to 6 clusters by underlying angle, not
   by keywords. Label clusters by angle: "use evolution as the control",
   "let natural variation be the perturbation", "change the unit of
   analysis", "kill the abundance confound first".

## Phase 3 — Validation (focus)

Rank by weighted score, exclude traps, take the top 3. Spawn one Agent
call per idea, in parallel, with the sample sheet, the idea, and this
instruction:

> You are in FOCUS mode. Make one promising idea concrete for this problem.
> In 4 to 8 sentences, sketch how it works: which data, which comparison,
> which statistics, which readout. Name the load-bearing assumption. Give
> the kill test: the analysis or experiment whose result would make you
> drop the idea, and what that result would look like. Give the positive
> control: known biology the approach must recover before anyone believes
> its new findings. Name the first concrete step, doable within a day with
> the data and compute at hand. Check prior work with at most three quick
> searches (a reference-library skill or PubMed/bioRxiv tools if
> available) and name the closest paper, or write "unchecked". Then give
> 3 to 5 child ideas: variations, hybrids, or things this unlocks.
> Output JSON only:
> `{"sketch": "...", "load_bearing_assumption": "...", "kill_test": "...",
> "positive_control": "...", "first_step": "...", "prior_work": "...",
> "children": ["...", ...]}`

If the prior-work check finds that an idea has already been done, say so
in the output and lower its novelty; do not hide it.

## Frames

Pick 5 per run (6 for high stakes).

| Frame | Vantage prompt | Tags |
|---|---|---|
| **reviewer 2** | You review this paper for a top journal and want to reject it. Which control is missing, which claim outruns the data, which alternative explanation was never excluded? Turn each objection into an analysis or design that would survive it. | skeptic, stats |
| **artifact hunter** | Assume the strongest signal in the data is technical: abundance or detectability, sequencing depth, plate position, run order, batch, cell cycle, sample purity, gene or protein length, how well studied a gene is. List the artefacts that could produce this result, then turn each into a way to detect, model, or exploit it. | skeptic, stats |
| **inversion** | Ask the opposite question. How would you guarantee that every top hit is an artefact, or that the screen finds nothing real? Then negate each answer into a design choice. | skeptic, design |
| **2005 microarray veteran** | You lived through microarrays, yeast two-hybrid and early GWAS. Where have you seen this exact claim before, what went wrong then, which artefact is being rediscovered, and which abandoned old idea now works at today's scale? | skeptic, wild |
| **particle physicist** | You search for rare signals in huge backgrounds. Apply blind analysis (fix the pipeline before looking at the target), the look-elsewhere effect, explicit background models, sideband controls, and injection tests (plant a fake signal and check you recover it). | stats, wild |
| **ground-truth builder** | You do not trust a method until it recovers planted truth. Design simulations, spike-ins, synthetic benchmarks, decoys (as in target-decoy search), and gold standards that are not derived from the same kind of data as the method. | stats, design |
| **ML engineer** | Frame this as a prediction task. What is the label, what are the features, how must the data be split to avoid leakage (sequence homology, same gene, same patient, same batch), and which shortcut would a model learn instead (abundance, length, annotation density)? | stats, compute |
| **econometrician** | You cannot run the experiment, so you look for natural experiments: genetic variants as instruments (QTLs, Mendelian randomisation), cancer mutations, drug side effects, differences between cell lines or species, discontinuities, difference-in-differences. Where has nature or someone else's study already done the perturbation? | design, stats |
| **epidemiologist** | Draw the causal graph. What confounds the comparison, which variable is a collider (studying only detected proteins, only essential genes, only solved structures), what is the dose-response, and what would the Bradford Hill criteria demand? | stats, design |
| **ecologist** | You estimate populations from incomplete samples. Treat missing values as non-detection: sampling effort, rarefaction, detection probability, occupancy models, capture-recapture. How many features really exist, and what does undersampling do to every downstream claim? | stats, wild |
| **group tester** | Steal pooling, barcoding, group testing, compressed sensing and combinatorial designs. How could many perturbations, samples or conditions share one measurement and be deconvolved afterwards? | design, wild |
| **public-data speedrunner** | The fastest legal route to the answer is someone else's data. Which public resource already measured this (PRIDE, GEO, DepMap, GTEx, UK Biobank, ProteomeTools, PDB, AlphaFold DB, MaveDB, ...)? Which skip avoids new experiments entirely? | design, wild |
| **one afternoon, no new data** | No new experiments, a laptop, one afternoon, only data already on disk. What is the crudest analysis that tests the load-bearing claim? | design, compute |
| **ideal experiment** | Any assay, any organism, unlimited samples, ten years. Design the experiment that would settle this. Then find the closest existing proxy and name what is lost in the gap. | design, wild |
| **bench scientist on Monday** | You receive the hit list on Monday with two weeks and a modest budget. Which hits do you test, with which assay, and which result would change your mind? Work back from validation to what the analysis should output. | bio, design |
| **neutralist** | Assume most of what you measure is biologically non-functional: most phosphosites, most binding events, most expression changes. Use conservation, species comparisons, coevolution and population variation to separate the functional minority from the noise. | bio |
| **structural biologist** | Put every hit on a 3D structure (PDB or AlphaFold). Interfaces, pockets, disorder, buried versus exposed, distances to known functional sites. What does position in 3D reveal that the list cannot? | bio |
| **zoom shifter** | Change the unit of analysis: gene ↔ isoform ↔ peptide ↔ residue ↔ domain ↔ complex ↔ pathway ↔ cell ↔ tissue ↔ species. The average cell does not exist. Which level makes the signal sharp, and which hides a mixture? | bio, design |
| **the cell itself** | You are the cell, not the analyst. You have no central planner, finite ribosomes, ATP and membrane space, and only local rules. What would you actually be optimising, and what does that predict in this data? | bio, wild |
| **10-year-old** | You are a curious 10-year-old who has never heard of a p-value. Ask naive, unencumbered questions: why would the cell do that, what if the machine is wrong, why not just look at all of them? | general, wild |
| **remove the load-bearing assumption** | Name what everyone treats as fixed: the reference proteome or genome is right, one gene makes one protein, missing means absent, the cell line is what its label says, the annotation is correct, abundance is at steady state. Imagine it is false. What becomes possible? | design, wild |
| **HPC engineer** | The full problem is 10 to 1000 times larger than memory: every structure, every sample, every pair. Think in I/O, file counts, sharding, indexes, embarrassingly parallel units, and approximations (sketching, MinHash, sampling). What design makes the proteome-wide version trivial? | compute |
| **downstream user** | Two years from now someone uses your output (hit list, atlas, model, pipeline) with the next database release, for a question you did not plan. What do they need, and what would silently mislead them? | compute, design |

### Picking frames

Every run includes:

- at least 1 `skeptic` frame, because in high-throughput data the most
  common failure is a confident artefact;
- at least 1 frame that finds a route to data (econometrician, public-data
  speedrunner, one afternoon, ideal experiment, group tester);
- at least 1 `wild` frame or cross-domain transplant (particle physicist,
  ecologist, group tester, the cell itself, 10-year-old).

Fill the remaining slots by problem type:

| Problem type | Lean toward |
|---|---|
| How to analyse a dataset | `stats`, `design` |
| From hit list to hypotheses, or prioritising hits | `bio`, bench scientist on Monday |
| A strange signal with no known cause | artifact hunter, inversion, ground-truth builder, zoom shifter, epidemiologist |
| A method, benchmark or predictor | ground-truth builder, ML engineer, reviewer 2 |
| A screen or experiment design | group tester, ideal experiment, ecologist, bench scientist on Monday |
| A proteome-scale pipeline or resource | HPC engineer, downstream user, one afternoon |

Vary the picks across runs so that rerunning on the same problem yields a
different candidate set.

## Trap catalogue

Use these names when flagging traps in Phase 2. A flag must say how the
trap applies to this problem, not only name it.

- **abundance confound:** the result tracks how much of the feature there
  is, or how detectable it is, rather than the biology claimed.
- **batch confound:** condition is aliased with batch, plate, run order or
  date.
- **study bias:** well-studied genes have more annotations, interactions
  and structures, so "enriched in known biology" partly means "enriched in
  studied biology".
- **circular benchmark:** the gold standard comes from the same kind of
  data, or the same data, that the method uses.
- **leakage:** related items (homologs, isoforms, the same gene, patient or
  batch) on both sides of a train/test split.
- **double dipping:** features selected and then tested on the same data.
- **enrichment storytelling:** a list of significant terms turned into a
  narrative, with no test that could have come out the other way.
- **forking paths:** many unreported analysis choices, so the nominal FDR
  is not the real one.
- **missing not at random:** absent values treated as random or as zero
  when they mean below detection.
- **compositional artefact:** proportions or relative abundances analysed
  as if independent.
- **mixture average:** a population average that describes no actual cell,
  patient or state (Simpson's paradox).
- **collider selection:** only detected, essential, solved, or surviving
  units analysed, which induces the association.
- **underpowered:** too few replicates or events for the claimed effect
  size.
- **one-dataset wonder:** works in one cell line, lab or cohort and has
  not been checked elsewhere.
- **already done:** published; cite it if the check found it.

## Output shape

Render in this order. Do not collapse it into prose; the structure is the
point.

1. **Brief.** The sample sheet, compressed to 2 to 4 lines, with any
   reframe.
2. **Wide set.** The full pool grouped by cluster, each cluster labelled
   by its angle. Each idea is one short phrase with a score chip such as
   `[N7 V8 F9 T6]` and its frame in brackets.
3. **Converge.** A shortlist of 2 to 4 ideas with the reason for each.
   Mark the non-obvious but viable pick with ★. List traps separately,
   each with its trap type and a one-line reason.
4. **Focus.** The 3 deepened ideas. For each: sketch, load-bearing
   assumption, kill test, positive control, first step, prior work, child
   ideas.
5. **Provocation.** One wildcard question or idea that opens a new
   direction if nothing landed.

## Anti-patterns

- **Pipeline-swapping is not divergence.** Ten normalisation methods, five
  clustering algorithms or three differential-expression tools are one
  idea with variations. If every candidate keeps the same comparison and
  the same readout, you have not diverged.
- **Ideas without a readout.** "Integrate with interaction networks" is
  not an idea until it says what is compared with what and what result
  would count.
- **Weird for its own sake, with no convergence.** A pile of 30 unsorted
  provocations is as useless as one safe answer. Always converge.
- **Novelty without testability.** A clever idea that cannot fail is a
  story generator. Score T honestly.
- **Walls of equally weighted prose.** Cluster, label, pull out the best.
- **Refusing to commit.** After diverging, take a position. "Here are 30
  ideas, you decide" is a cop-out.
- **Skipping the isolation invariant.** Writing the branches one after
  another in one context gives you one wider thought, not data-adhd. Use
  parallel Agent calls.

## Calibration

- **How many ideas?** Scale to stakes. A narrow question (which control
  for this comparison) = 3 frames × 4 ideas, and skip Phase 3 if the
  shortlist is clear. A project direction or a screen design = 6 frames ×
  8 ideas. Default is 5 × 6 = 30.
- **How weird?** For a grant, a paper or a screen that cannot be rerun,
  label wild cards clearly so that they do not read as unserious. For open
  brainstorming, let them run.
- **When to stop?** When new candidates repeat the shape of existing ones,
  the space is mapped. Do not pad.

## Cost

5 or 6 diverge + 3 focus ≈ 9 Agent calls per run, plus up to 9 literature
searches in Phase 3. About 5 to 10x a single answer. Use it at decision
points where the obvious answer is expensive to get wrong.

## Lineage

Adapted from the `adhd` skill (https://github.com/UditAkhourii/adhd, MIT
licence, copyright 2026 ADHD contributors; the full notice is in
`LICENSE` at the root of the euler-vibe repository). The two-phase loop, the isolation invariant, the scored and
clustered converge step and the output shape are kept from the original.
New here: the sample sheet (Phase 0), the testability axis, the trap
catalogue, the kill test, positive control and prior-work check in Phase
3, and frames for high-throughput biology. Kept or adapted from the
original frames: inversion, 10-year-old, remove the load-bearing
assumption, zero budget (as one afternoon), infinite budget (as ideal
experiment), speedrunner (as public-data speedrunner), regulator (as
reviewer 2), competitor (as artifact hunter), hardware engineer (as HPC
engineer), 3am on-call (as downstream user), ant colony (as the cell
itself), logistics batching (as group tester). Dropped: biology (not
cross-domain for biologists), game design and markets (weak fit).
