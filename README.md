## Descriptions of each file in this folder

#### ZooplanktonPlots.Rmd
> This markdown file visualizes the filtered data, looking at trends and distributions. Different meshes for the sdmTMB model are
> plotted for comparison. Predictor variables are plotted against density to look for potential trends.

#### zooplankton sdmTMB pt1.Rmd
> This is the initial exploration of sdmTMB comparing only salinity, temperature, and chlorophyll as potential predictor variables.
> AIC comparison is used to decide whether a spline smoother is needed for each variable. The best model identified is that with
> temperature and chlorophyll, and both spatial and spatiotemporal random fields. Model diagnostics show a good fit. The deviance
> explained shows how much of the variance is explained by each model, so you can see how much the spatial and spatiotemporal random
> fields help the model fit.

#### zooplankton sdmTMB pt2.Rmd
> This file compares sdmTMB models adding in day of year and station depth as predictor variables. The approach taken in this analysis
> is beginning with a fully saturated model, removing one predictor variable at a time, and comparing with AIC to find the best model.
> The best model is that with temperature, day of year, and station depth as predictors, and both spatial and spatiotemporal random
> fields. Model diagnostics indicate a good fit. A matrix of deviance explained along with delta AIC values is presented as well.

#### zooplankton sdmTMB pt3.Rmd
> In this file, I begin testing out smaller details of the sdmTMB framework. The first tests compare the type of spatiotemporal
> random field: "iid" (independent and identically distributed), "ar1" first order autoregressive, and "rw" random walk. Brian Burke
> suggested a new time framework (by year rather than by month), which is implemented in this file. A time-varying intercept is also
> tested here. Model fits are evaluated and documented.
