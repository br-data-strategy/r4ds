################################################################################
# Group Review 1: The Simpsons Dataset
# Jorge Martinez
# November 25, 2025
################################################################################

# For this group review, we will explore the Simpsons Dataset from Kaggle by 
# Prashant Banerjee.

# load libraries
library(tidyverse)
library(janitor)
library(scales)
library(plotly)

# load data

# Option 1: tidytuesdayR package 
## install.packages("tidytuesdayR")

tuesdata <- tidytuesdayR::tt_load('2025-02-04')
## OR
# tuesdata <- tidytuesdayR::tt_load(2025, week = 5)

characters <- tuesdata$simpsons_character
episodes <- tuesdata$simpsons_episode
locations <- tuesdata$simpsons_location
lines <- tuesdata$simpsons_script_lines


# explore data sets -------------------------------------------------------

#### characters
names(characters)
head(characters)
table(characters$normalized_name)

length(unique(characters$name)) # all unique obs

# filter for bart
bart <- characters |> 
  filter(str_detect(normalized_name, "bart"))

#### episodes
names(episodes)
head(episodes)
table(episodes$title) 
# ooo, maybe explore Tree House of Horror and style it with black background
length(unique(episodes$id)) # all unique obs

# are episode ids the same as number in series
epi <- episodes |> 
  select(id, number_in_series) |> 
  mutate(same_id=if_else(id==number_in_series, TRUE, FALSE))

table(epi$same_id)


#### locations
names(locations)
head(locations)
table(locations$name)
length(unique(locations$normalized_name))

#### scrip tlines
names(simpsons_script_lines)
head(simpsons_script_lines)
table(simpsons_script_lines$raw_character_text)
length(unique(simpsons_script_lines$id))


# group review questions --------------------------------------------------

# What are the most frequently used locations in the series, and do specific
# locations correspond to higher IMDb ratings for episodes?

# first, pull vars from lines
ln <- lines |> 
  select(id, episode_id, location_id:raw_location_text)

# pull ratings
imdb <- episodes |> 
  select(id, title, imdb_rating, imdb_votes, us_viewers_in_millions,
         image_url) |> 
  rename(episode_id=id)

# merge
ln_imdb <- left_join(ln, imdb, by="episode_id")

# add normalized text
data <- left_join(ln_imdb, locations, by=c("location_id"="id")) |> 
  mutate(treehouse=str_detect(title,"Treehouse of Horror"))

# most frequently used locations in series
loc_freq <- data |> 
  group_by(normalized_name) |> 
  tally() |> 
  arrange(desc(n))

loc_rate <- data |> 
  group_by(normalized_name) |> 
  summarize(n=n(),
            avg_rating=mean(imdb_rating, na.rm=TRUE)) |> 
  arrange(desc(n))

# bar chart for top locations
loc_rate |> 
  slice_max(n, n=10) |> 
  ggplot(aes(n, reorder(normalized_name,n), 
             label=comma(n))) +
  geom_col(fill="#FFD90F") +
  geom_text(hjust=1.05, color="black") +
  labs(x="Location frequency",
       y="Location",
       title="Top 10 Simpsons Locations, 2010-2016") +
  theme_minimal() +
  theme(plot.title = element_text(face="bold",
                                  size = 18),
        panel.grid.major = element_blank(), 
        panel.grid.minor = element_blank(),
        strip.text = element_text(face="bold",
                                  size=11),
        legend.position = "bottom")

# relationship between location and ratings

# explore ratings and location counts
p1 <- loc_rate |> 
  ggplot(aes(n, avg_rating,
             label=normalized_name)) +
  geom_point()

ggplotly(p1)

summary(loc_rate$avg_rating)
summary(loc_rate$n)
median(loc_rate$n, na.rm = TRUE)

p2 <- loc_rate |> 
  filter(n < 300) |> 
  ggplot(aes(n, avg_rating,
             label=normalized_name)) +
  geom_point()

ggplotly(p2)

# need to look deeper into episode ratings and then locations
episode_rate <- data |> 
  group_by(normalized_name, title) |> 
  summarize(n=n(),
            avg_rating=mean(imdb_rating, na.rm=TRUE)) |> 
  arrange(desc(n))

# Is there a relationship between the number of U.S. viewers (in millions) and the
# IMDb ratings or votes for episodes?

# explore data visually with scatter plot
episodes |> 
  ggplot(aes(us_viewers_in_millions, imdb_rating)) +
  geom_point(alpha=0.75) + 
  geom_smooth() +
  # geom_smooth(method=lm) +
  theme_minimal()

# investigate plot episodes with plotly tooltips
p3 <- episodes |> 
  ggplot(aes(us_viewers_in_millions, 
             imdb_rating,
             label=title)) +
  geom_point(alpha=0.75) + 
  geom_smooth() +
  theme_minimal()

ggplotly(p3)

# use smplot2 package to generate statistics on plot
library(smplot2)

episodes |> 
  ggplot(aes(us_viewers_in_millions, imdb_rating)) +
  geom_point(alpha=0.75) + 
  #geom_smooth() +
  sm_statCorr() +
  theme_minimal()

# use corrplot package to create correlation matrix and visualize
library(corrplot)

m <- episodes |> 
  select_if(is.numeric) |> 
  drop_na()

M <- cor(m)

corrplot(M, method="circle", addCoef.col = "black", type="lower")