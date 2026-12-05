# Reference numbers of the R package egor for cscripts/test_ego_survey.do
# Run from the package directory: Rscript cscripts/ref/egor_survey.R
.libPaths(c('/private/tmp/claude-501/-Users-tgrund-FILES-NEW-SOFTWARE-nwcommands/adf7c246-3890-4721-b70b-15df7dbad5c9/scratchpad/rlib', .libPaths()))
suppressMessages({library(egor); library(dplyr); library(tidyr)})
out <- "cscripts/ref/egor"
dir.create(out, showWarnings = FALSE, recursive = TRUE)

write_set <- function(e, tag) {
  egos <- as_tibble(e$ego); alters <- as_tibble(e$alter); aa <- as_tibble(e$aatie)
  egos <- egos %>% mutate(across(where(is.factor), as.character))
  fix <- function(d) { names(d) <- gsub(".", "_", sub("^[.]egoID$", "egoid", sub("^[.]altID$", "alterid", sub("^[.]srcID$", "src", sub("^[.]tgtID$", "tgt", names(d))))), fixed = TRUE); d }
  alters <- alters %>% mutate(across(where(is.factor), as.character))
  write.csv(fix(egos),   file.path(out, paste0(tag, "_egos.csv")),   row.names = FALSE, na = "")
  write.csv(fix(alters), file.path(out, paste0(tag, "_alters.csv")), row.names = FALSE, na = "")
  write.csv(fix(aa),     file.path(out, paste0(tag, "_aaties.csv")), row.names = FALSE, na = "")

  dens <- ego_density(e)                       # alter-alter ties / possible pairs
  size <- alters %>% count(.egoID, name = "nalters")
  res <- egos %>% select(.egoID) %>% left_join(size, by = ".egoID") %>%
    mutate(nalters = ifelse(is.na(nalters), 0L, nalters)) %>%
    left_join(dens %>% rename(density = density), by = ".egoID")
  comp <- composition(e, sex, absolute = TRUE)
  comp <- comp %>% rename_with(~ paste0("n_sex_", .x), -.egoID)
  comp2 <- composition(e, country, absolute = TRUE)
  comp2 <- comp2 %>% rename_with(~ paste0("n_country_", .x), -.egoID)
  res <- res %>% left_join(comp, by = ".egoID") %>% left_join(comp2, by = ".egoID")
  res <- res %>% left_join(comp_ei(e, "sex", "sex"), by = ".egoID") %>% rename(ei_sex = ei)
  res <- res %>% left_join(alts_diversity_count(e, "country"), by = ".egoID") %>% rename(div_country = diversity)
  res <- res %>% left_join(alts_diversity_entropy(e, "country"), by = ".egoID") %>% rename(ent_country = entropy)
  res <- res %>% left_join(ego_constraint(e), by = ".egoID")
  res <- res %>% mutate(across(where(is.numeric), ~ ifelse(is.nan(.x), NA, .x)))
  names(res) <- gsub("[^A-Za-z0-9_]", "", gsub("<NA>", "NA", sub("^[.]egoID$", "egoid", names(res))))
  write.csv(res, file.path(out, paste0(tag, "_ref.csv")), row.names = FALSE, na = "")
}

# the example data of egor
write_set(egor32, "egor32")

# a small data set with the awkward cases
egos <- tibble(.egoID = 1:8, sex = c("w","m","w","m","w","m","w",NA))
alters <- tibble(
  .egoID = c(1,1,1,1, 3, 4,4, 5,5,5,5, 6,6,6,6, 7,7,7, 8,8),
  .altID = c(1,2,3,4, 1, 1,2, 1,2,3,4, 1,2,3,4, 1,2,3, 1,2),
  sex     = c("w","m","m","w", "m", "w","w", "m","w",NA,"m", "w","m","w","m", "w","w","w", "m","w"),
  country = c("A","B","A","C", "B", "A","A", "C","B","B",NA, "A","B","C","A", "B","B","B", "A","C"))
aaties <- tibble(
  .egoID = c(1,1,1, 5,5, 6,6,6,6,6,6, 7, 8),
  .srcID = c(1,1,2, 1,2, 1,1,1,2,2,3, 1, 1),
  .tgtID = c(2,3,4, 2,3, 2,3,4,3,4,4, 2, 2),
  weight = c(1,2,1, 1,1, 1,1,1,1,1,1, 1, 3))
e2 <- egor(alters, egos, aaties,
           ID.vars = list(ego = ".egoID", alter = ".altID", source = ".srcID", target = ".tgtID"))
write_set(e2, "hand")
