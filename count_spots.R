# commands to interpret point counts from ImageJ

# assume dataframe df representing a single well
# columns: ...1 [row number], Label, X, Y, Slice

require(tidyverse)

dataName = "b3"

df_mod <- df %>% group_by(Slice)

well_summary <- df_mod %>% summarize(Count = n(), Well = substring(Label[1], 0, 2))
