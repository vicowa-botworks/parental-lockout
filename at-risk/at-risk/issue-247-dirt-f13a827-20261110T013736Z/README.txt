restored-by: supervisor
why: factory/common.sh:1222 had the stop-reason case arms replaced by ZZZ_MUT_A/ZZZ_MUT_B; neither name appears anywhere else in the tree, no scripts/mutations set defines them, and no selftest leg applies them, so it is a hand-applied break left applied, not deliverable work. Bytes preserved here; the tree was restored to the shipped pattern.
