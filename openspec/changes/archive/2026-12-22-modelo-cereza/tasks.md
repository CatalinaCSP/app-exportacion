## 1. Año Nuevo Chino

- [x] 1.1 Variable con los días al Año Nuevo Chino (tabla 2014–2032) y validación realista
- [x] 1.2 Descartada: no baja el error de la cereza

## 2. Valor central

- [x] 2.1 Medir cuántos pronósticos copian el precio del año anterior
- [x] 2.2 Valor central como promedio de los cuantiles 40, 50 y 60; validación realista
- [x] 2.3 Reentrenar con `actualizar_todo.R --forzar`

## 3. Datos semanales y competencia

- [x] 3.1 Semanales: no se hacen (condicionados al Año Nuevo Chino)
- [x] 3.2 Competencia: probar Eurostat Comext y la API del Census; dejar la propuesta

## 4. Verificación

- [x] 4.1 Prueba: menos de 2% de valores centrales iguales al año anterior
- [x] 4.2 `Rscript tests/test_app.R` termina con "app ok"
