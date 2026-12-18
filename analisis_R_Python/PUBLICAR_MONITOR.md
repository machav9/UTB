# Monitor de continuidad TB · Perú

## Abrir en RStudio

Abra MonitorTB/MonitorTB.Rproj y después app.R. Pulse Run App. El proyecto usa la base compacta incluida y no requiere los archivos Excel ni las capas originales al iniciar. En un equipo nuevo instale las dependencias desde la consola de R.

```r
install.packages(c("shiny","leaflet","sf","data.table","ggplot2","promises","htmlwidgets","htmltools","httr2","commonmark","stringi","jsonlite","askpass","rsconnect"))
```

## Configurar el chat una sola vez por entorno

La aplicación lee la variable OPENAI_API_KEY del servidor al iniciar. No solicita claves a los visitantes. El modelo predeterminado es gpt-4.1-mini y puede cambiarse con UTB_MODEL. Si el entorno no tiene clave, las demás pestañas siguen disponibles.

En RStudio local, compruebe con `nzchar(Sys.getenv("OPENAI_API_KEY"))`. Si devuelve FALSE, abra el script externo configurar_monitor.R y pulse Source. El diálogo ocultará la entrada. Este método guarda la clave en texto plano en ~/.Renviron del usuario, con permisos de propietario en sistemas compatibles. Mantenga ese archivo fuera de la carpeta publicada y de repositorios. Puede usar un gestor de secretos institucional para suministrar la misma variable.

## Publicar

1. Desde el proyecto, compruebe el contenido con `rsconnect::listDeploymentFiles(".")`. Solo se requieren app.R, chat.R, asistente.R, vistas.R, base.RData y los tres archivos de www.
2. En RStudio use Publish con la cuenta y el destino autorizados. Para Posit Connect con capacidad de gestión de variables, configure OPENAI_API_KEY en el entorno privado del contenido y reinicie la aplicación. También puede usar `rsconnect::deployApp(appDir=".", envVars="OPENAI_API_KEY")` si el servidor admite la transferencia de variables y es el destino de confianza seleccionado. La clave local no se copia por el mero hecho de publicar.
3. Si el destino no admite secretos de servidor, utilice un servicio intermedio autenticado administrado por su institución o un alojamiento compatible. No coloque credenciales en www, app.R ni en el ZIP. La integración incluida necesita una variable privada del servidor para funcionar.
4. Restrinja el acceso a usuarios autorizados y configure límites de gasto antes de habilitar consultas. Cada pregunta envía a OpenAI la consulta, hasta dos intercambios previos y resultados agregados, incluidos los 25 territorios de la matriz, indicadores sociales, TB de la selección y resultados nacionales del modelo. No envía nombres de pacientes, direcciones de establecimientos ni la base cartográfica. No incluya datos sensibles en preguntas. El chat usa store=false y mantiene hasta seis turnos en la sesión. Al cambiar de selección o limpiar se borra el historial de la interfaz.
5. Verifique conexión saliente a api.openai.com desde el servidor y acceso del navegador a tile.openstreetmap.org. Para tráfico intenso use un proveedor de teselas adecuado al volumen. La capa base de calles depende de la red. La publicación externa queda a cargo del titular de la cuenta.

## Uso e interpretación

La ventana prospectiva de la matriz no coincide con toda la serie del gráfico de dengue. Compare territorios dentro de cada ventana. Las cifras nacionales de dengue son sumas parciales de departamentos con datos, las de procesos son medianas departamentales sin ponderar. El análisis de utilidad siempre es conjunto. Las simulaciones de expertos se ejecutan en una ventana separada y se pueden exportar sin alterar la matriz predeterminada.

Los puntos de salud representan registros geolocalizados, sin verificación de que presten servicios de TB. Las capas de exposición no describen inundaciones en tiempo real. Los registros sin asignación única se excluyeron y permanecen en las fuentes.

## Actualización desde el proyecto UTB original

Ejecute evaluar.R desde desarrollo_utb/11_recalibracion y luego `Rscript desarrollo_utb/11_recalibracion/preparar.R` desde UTB. Revise periodos, coberturas y textos de interpretación antes de sustituir el corte. Para correr las pruebas sin conectar con OpenAI ejecute `Rscript ../desarrollo_utb/11_recalibracion/prueba.R` desde MonitorTB en la estructura original.
