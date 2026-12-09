# Planner catalog

`catalog.json` is the list of service packages the planner chooses from: 2,222 options
(762 listings, each with up to three package tiers) across 13 kinds of work.

Each option has a listing ID, title, kind of work (`step`), tier, price in pesos, delivery
days, weighted rating (`trust`) and review count.

## Where it comes from

The file was produced by our Data Science project's cleaning pipeline from the
[Fiverr Gigs dataset](https://huggingface.co/datasets/Ahad690/fiverr-gigs) (Ahad690, CC BY 4.0):

1. 102,196 raw rows were reduced to 1,325 deduplicated records.
2. Prices were converted to pesos at the BSP reference rate of ₱64.1090 per US dollar (December 4, 2026).
3. Only CommiLink's four categories (Design, Programming, Video, Writing) were kept, and only
   kinds of work with at least 30 records.
4. The weighted rating is a Bayesian average of star ratings: (20 × m + n × r) / (20 + n),
   where r is the listing's rating, n its review count and m the mean rating of all rated listings.

This copy is frozen so the benchmark always runs on the same data.

SHA-256: `45452603312818744a1a8deb5edef25570aaf12a4800e98482d86257f35608e2`
