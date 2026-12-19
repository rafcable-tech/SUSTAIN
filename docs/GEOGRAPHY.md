# Offline atlas

The game ships two north-up maps in `assets/atlas/`. The world sheet gives geographic context. The European sheet adds detail for the British supply network and the Eastern European campaign. The maps work offline, including when the game is exported.

| Sheet | Pixels | Western edge | Eastern edge | Northern edge | Southern edge | Grid |
| --- | --- | --- | --- | --- | --- | --- |
| `world.jpg` | 4096 × 2048 | 180° W | 180° E | 90° N | 90° S | 10° |
| `europe.jpg` | 4096 × 2528 | 14° W | 46° E | 62° N | 43° N | 2° |

Both use equirectangular coordinates. To place a longitude and latitude on either sheet, use signed decimal degrees with east and north positive. Compute the normalised position as `u = (longitude - west) / (east - west)` and `v = (north - latitude) / (north - south)`. Multiply by the sheet's displayed width and height, then add its top-left offset. The renderer expands north–south distances at regional zoom levels to approximate the local scale around 52° N. The European coverage extends east of Moscow while keeping the texture within a 4096-pixel limit.

The JPEG files contain only the geographic backdrop. Terrain shading combines land cover and shaded relief. Coastal bands indicate proximity to land and the offshore shading incorporates ocean relief. Faint roads, railway lines, towns and administrative boundaries on the European sheet provide context. Scenario data determines which links and locations the player can use. Boundaries reflect the source data's generalisations and disputed areas may differ from national maps.

The two `.jpg.import` sidecars enable desktop S3TC compression and mipmaps. Godot 4.8 reports around 11.9 MiB of compressed texture data for the pair, including all mip levels. Keep these settings when replacing a sheet with a new image. Preserve its geographic extent or change the projection in the renderer to match.

## Sources and rights

Made with [Natural Earth](https://www.naturalearthdata.com/). Tom Patterson, Nathaniel Vaughn Kelso and the other contributors released the raster and vector layers into the [public domain](https://www.naturalearthdata.com/about/terms-of-use/). All layers are from the 1:10 million series. The links below point to the original downloads for map authors. The game makes no network requests for them.

| Layer | Source release |
| --- | --- |
| [Natural Earth I land cover and shaded relief](https://naturalearth.s3.amazonaws.com/10m_raster/NE1_HR_LC_SR.zip) | 2.0.0 |
| [Greyscale shaded relief with ocean bottom](https://naturalearth.s3.amazonaws.com/10m_raster/GRAY_HR_SR_OB.zip) | 2.0.0 |
| [Countries](https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_admin_0_countries.zip) | 5.1.1 |
| [Land boundaries](https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_admin_0_boundary_lines_land.zip) | 5.1.0 |
| [State and province lines](https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_admin_1_states_provinces_lines.zip) | 5.1.0 |
| [Lakes](https://naturalearth.s3.amazonaws.com/10m_physical/ne_10m_lakes.zip) and [rivers](https://naturalearth.s3.amazonaws.com/10m_physical/ne_10m_rivers_lake_centerlines.zip) | 5.0.0 |
| [Roads](https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_roads.zip) | 5.0.0 |
| [Railways](https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_railroads.zip) and [urban areas](https://naturalearth.s3.amazonaws.com/10m_cultural/ne_10m_urban_areas.zip) | 4.1.0 |
