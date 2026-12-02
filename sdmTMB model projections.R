## mapping work in progress...


library(sf)
library(terra)
library(tigris)
library(mapview)
library(sdmTMB)
library(sdmTMBextra) 
library(marmap)  

#These smoother plots are based on the best model from zooplankton sdmTMB pt2.Rmd
#===========some code to visualize smoother on depth==============================================

nd <- data.frame(
  stanDepth = seq(min(bestModel$data$stanDepth), max(bestModel$data$stanDepth), length.out = 100),
  stanDay = mean(bestModel$data$stanDay),
  stanTemp = mean(bestModel$data$stanTemp),
  Year = 1998 # any single valid observed time value
)

p <- predict(bestModel, newdata = nd, se_fit = TRUE, re_form = NA)

ggplot(p, aes(x = stanDepth, y = est)) +
  geom_ribbon(aes(ymin = est - 1.96 * est_se, ymax = est + 1.96 * est_se), alpha = 0.2) +
  geom_line() +
  labs(y = "Predicted (link scale)", x = "stanDepth") +
  theme_bw()


#=========code to visualize smoother on day of year==============================================

nd1 <- data.frame(
  stanDay = seq(min(bestModel$data$stanDay), max(bestModel$data$stanDay), length.out = 100),
  stanDepth = mean(bestModel$data$stanDepth),
  stanTemp = mean(bestModel$data$stanTemp),
  Year = 1998 # any single valid observed time value
)

p1 <- predict(bestModel, newdata = nd1, se_fit = TRUE, re_form = NA)

ggplot(p1, aes(x = stanDay, y = est)) +
  geom_ribbon(aes(ymin = est - 1.96 * est_se, ymax = est + 1.96 * est_se), alpha = 0.2) +
  geom_line() +
  labs(y = "Predicted (link scale)", x = "stanDay") +
  theme_bw()


#==========code to visualize smoother on temperature=============================================

nd2 <- data.frame(
  stanTemp = seq(min(bestModel$data$stanTemp), max(bestModel$data$stanTemp), length.out = 100),
  stanDay = mean(bestModel$data$stanDay),
  stanDepth = mean(bestModel$data$stanDepth),
  Year = 1998 # any single valid observed time value
)

p2 <- predict(bestModel, newdata = nd2, se_fit = TRUE, re_form = NA)

ggplot(p2, aes(x = stanTemp, y = est)) +
  geom_ribbon(aes(ymin = est - 1.96 * est_se, ymax = est + 1.96 * est_se), alpha = 0.2) +
  geom_line() +
  labs(y = "Predicted (link scale)", x = "stanTemp") +
  theme_bw()


#===========prediction code template given to me================================================

latRange <- c(40, 48)
longRange <- c(-126, -123)

bathyData <- getNOAA.bathy(
  lon1 = longRange[1],
  lon2 = longRange[2],
  lat1 = latRange[1],
  lat2 = latRange[2],
  resolution = 3
)

plot(bathyData)

bathy_df <- fortify(bathyData) %>%
  rename(
    Longitude = x,
    Latitude  = y,
    Depth     = z
  ) %>%
  filter(Depth < 0)


bathy_sf <- st_as_sf(
  bathy_df,
  coords = c("Longitude", "Latitude"),
  crs = 4326
)

bathy_sf_utm <- st_transform(bathy_sf, 32610)


coords_utm <- st_coordinates(bathy_sf_utm)

bathy_df_utm <- bathy_sf_utm %>%
  st_drop_geometry() %>%
  mutate(
    X = coords_utm[,1],
    Y = coords_utm[,2]
  )


bathy_rast <- rast(
  bathy_df[, c("Longitude", "Latitude", "Depth")],
  type = "xyz",
  crs = "EPSG:4326"
)

bathy_rast_utm <- terra::project(
  bathy_rast,
  "EPSG:32610)")


plot(bathy_rast_utm)

water_rast <- bathy_rast_utm < 0

water_poly <- as.polygons(
  water_rast,
  dissolve = TRUE
)

water_poly <- st_as_sf(water_poly)

plot(st_geometry(water_poly), col = "lightblue")

outer_boundary <- st_as_sf(
  as.polygons(ext(bathy_rast_utm), crs = crs(bathy_rast_utm))
)
plot(st_geometry(outer_boundary), col = "lightblue")

outer_geom <- st_geometry(outer_boundary)
water_geom <- st_union(st_geometry(water_poly))

land_geom <- st_difference(outer_geom, water_geom)

land_sf <- st_sf(geometry = land_geom)

# Inspect the resulting land and water polygons.
plot(st_geometry(land_sf), col = "lightblue")
plot(st_geometry(water_poly), col="lightblue")

grid_5km <- st_make_grid(
  water_poly,
  cellsize = 5000,   # meters (UTM)
  square = TRUE
)

grid_5km_sf <- st_sf(grid_id = seq_along(grid_5km), geometry = grid_5km) %>%
  st_intersection(st_sf(geometry = water_poly))

summary(grid_5km_sf)

# Visualize the prediction grid.
ggplot(grid_5km_sf) +
  geom_sf(fill = "lightblue", color = "black") +
  labs(title = "5 km Grid Over Water Area") +
  theme_minimal()

grid_pts <- st_centroid(grid_5km_sf)

zooplankton_sf <- st_as_sf(
  densityFiltered,
  coords = c("Long", "Lat"),
  crs = 4326
) %>%
  st_transform(32610)  # UTM meters

bufferval <- st_buffer(st_union(zooplankton_sf), dist = 100000)  # in m

inside <- st_within(grid_pts, bufferval, sparse = FALSE)[,1]

grid_pts <- grid_pts[inside, ]

grid_pts_df <- data.frame(
  X = st_coordinates(grid_pts)[,1]/1000,
  Y = st_coordinates(grid_pts)[,2]/1000
)

ll <- st_transform(grid_pts, 4326)

grid_pts_df$Longitude <- st_coordinates(ll)[,1]
grid_pts_df$Latitude  <- st_coordinates(ll)[,2]

bathy_data3 <- getNOAA.bathy(lon1 = min(grid_pts_df$Longitude)-0.1,
                             lon2 = max(grid_pts_df$Longitude)+0.1,
                             lat1 = min(grid_pts_df$Latitude)-0.1,
                             lat2 = max(grid_pts_df$Latitude)+0.1,
                             resolution = 2) # 2 minute

predgrid2<-get.depth(bathy_data3,
                     x = grid_pts_df$Longitude,
                     y = grid_pts_df$Latitude,
                     locator = FALSE)

predgrid2<-rename(predgrid2, Depth=depth, Longitude=lon, Latitude=lat)

predgrid2 <- replicate_df(predgrid2, "MonthByYear", unique(densityFiltered$MonthByYear))

predgrid2 <- predgrid2 %>% filter(Depth < -15, Depth > -500) %>%
  mutate(Depth = -Depth)

predgrid2 <- sdmTMB::add_utm_columns(predgrid2,ll_names=c("Longitude","Latitude"),units="km",
                                     utm_crs = 32610)

ggplot(predgrid2,aes(x=X,y=Y)) +
  geom_point(size=0.2) +
  labs(title = "5 km Grid Over Water Area") +
  geom_point(data=predgrid2,aes(x=X,y=Y),color="red",size=0.2)+
  ggtitle("5 km Grid Over Water Area (UTM) with Lat/Lon Grid in red")+
  theme_minimal()

predgrid2 <- predgrid2 %>%
  mutate(stanTemp = mean(densityFiltered$stanTemp),
         stanDepth = scale(Depth))

predUTM <- predict(
  monthlyIIDFit,
  newdata = predgrid2,
  xy_cols = c("X", "Y"),,
  return_tmb_object = TRUE
)

predgrid2$predictedDensity <- predUTM$data$est

abundanceUTM <- get_index(
  predUTM,
  area = 25,  #5 km squared per square
  bias_correct = TRUE)

#too large for the computer's memory, need to reduce resolution to plot
ggplot(grid_5km_sf) + geom_sf() +
  geom_raster(data = predgrid2, aes(x = X * 1000, y = Y * 1000, fill = exp(predictedDensity))) +
  scale_fill_viridis_c() +
  theme_light() +
  labs(fill = "Predicted\ndensity") +
  labs(x = "Longitude", y = "Latitude")
