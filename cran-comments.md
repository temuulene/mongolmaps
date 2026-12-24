## Update from 0.2.0 to 0.3.0

This update adds palette, legend and tile options to mn_leaflet(), speeds up
joins, name matching and water removal, and fixes map fills, legends, joins and
cache helpers; see NEWS.md. No functions were removed. There are no changes to
the maintainer, package licence or bundled data licences.

## Offline checks and downloaded data

Examples requiring remote data run only when NOT_CRAN is explicitly true.
CRAN-mode tests use temporary fixtures and mocked downloads. Remote data are
downloaded only on request into tools::R_user_dir("mongolmaps", "cache");
mn_cache_list(), mn_cache_verify() and mn_cache_clear() manage the cache.
Sources and their licences are documented in inst/COPYRIGHTS.

The mn_bags() file-import example requires boundary data supplied by the
National Statistics Office of Mongolia on request; it cannot run without
that file. The help page also runs mn_bags() without a file to show guidance.

## R CMD check results

Local Windows 11 x86_64, R 4.6.1, with CRAN mongolstats 0.4.0:

0 errors | 0 warnings | 0 notes

The source archive was checked with --as-cran and remote incoming checks,
including the PDF reference manual, examples, tests and vignette rebuilding.
GitHub Actions checks cover Linux R-devel, R-release and R-oldrel-1, Windows
R-release and macOS R-release, with --as-cran and NOT_CRAN=false.

Mongolian terms in DESCRIPTION (aimags, soums, khoroos, Ulaanbaatar) and the
terms crosswalk and subdistricts are intentional.

## Reverse dependencies

The only CRAN reverse dependency is mongolstats (reverse Suggests), which has
the same maintainer. CRAN mongolstats 0.4.0 was checked against this version and
showed no new problems.
