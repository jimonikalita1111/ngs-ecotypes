"""Checks that every tool the pipeline needs is installed. Run: .venv/bin/python envs/check_env.py"""
import importlib, os, subprocess, sys, warnings
warnings.filterwarnings("ignore")
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ok = True

print(f"Python {sys.version.split()[0]}")
for mod in ["scanpy", "anndata", "numpy", "scipy", "pandas", "matplotlib", "sklearn",
            "igraph", "leidenalg", "scrublet", "celltypist", "liana", "yaml"]:
    try:
        m = importlib.import_module(mod)
        print(f"  OK   {mod:12s} {getattr(m, '__version__', '')}")
    except Exception as e:
        ok = False; print(f"  FAIL {mod:12s} {e}")

r = subprocess.run(["Rscript", "-e",
    'p <- c("NMF","config","argparse","HiClimR","matrixTests","ComplexHeatmap","data.table","doParallel",'
    '"ggplot2","reshape2","viridis","cluster","circlize","cowplot","colorspace","RColorBrewer","plyr","Matrix","Biobase");'
    'm <- p[!sapply(p, requireNamespace, quietly=TRUE)]; cat(R.version.string, "\\n");'
    'if (length(m)) {cat("MISSING:", m, "\\n"); quit(status=1)} else cat("all", length(p), "R packages OK\\n")'],
    capture_output=True, text=True)
print("  " + (r.stdout.strip() or r.stderr.strip()).replace("\n", "\n  "))
ok &= r.returncode == 0

eco = os.path.join(root, "tools", "ecotyper", "EcoTyper_discovery_scRNA.R")
print(("  OK   " if os.path.isfile(eco) else "  FAIL ") + "EcoTyper scripts in tools/ecotyper")
ok &= os.path.isfile(eco)

# tiny end-to-end smoke test: scanpy clustering + LIANA on toy data
try:
    import scanpy as sc, numpy as np, liana as li
    a = sc.datasets.pbmc68k_reduced()
    sc.pp.neighbors(a); sc.tl.leiden(a, flavor="igraph", n_iterations=2, directed=False, key_added="cl")
    li.mt.rank_aggregate(a, groupby="bulk_labels", use_raw=True, verbose=False, n_perms=20, seed=0)
    print(f"  OK   smoke test: {a.obs['cl'].nunique()} clusters, {len(a.uns['liana_res'])} LIANA interactions")
except Exception as e:
    ok = False; print(f"  FAIL smoke test: {e}")

print("\nALL OK" if ok else "\nSOMETHING FAILED - send this output")
sys.exit(0 if ok else 1)
