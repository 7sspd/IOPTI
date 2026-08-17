# IOPTI - Optimizador integral para Windows 10/11

IOPTI es un optimizador completo para Windows 10 y Windows 11 escrito en PowerShell. Está pensado para administradores y usuarios avanzados que quieren aplicar mejoras de rendimiento, privacidad, red, almacenamiento, juegos, servicios, mantenimiento y reparación del sistema desde un único punto controlado.

> **Importante:** ejecuta el script como administrador. Antes de aplicar cambios, IOPTI puede crear un punto de restauración y guardar una copia de seguridad de las claves de registro modificadas.

## Funciones principales

- Perfil interactivo o ejecución por parámetros.
- Punto de restauración opcional antes de modificar el sistema.
- Copia de seguridad automática de claves de registro afectadas.
- Planes de energía de alto rendimiento y ajuste de suspensión/hibernación.
- Limpieza de archivos temporales, cachés comunes y papelera.
- Optimización de red: DNS, TCP autotuning, caché DNS y tareas de reparación.
- Ajustes de privacidad y telemetría razonables para Windows 10/11.
- Optimización gaming: Game Mode, Game DVR, aceleración GPU programada cuando esté disponible.
- Ajustes de servicios no esenciales con modo seguro/conservador.
- Reparación del sistema con DISM, SFC y CHKDSK opcional.
- Optimización de unidades con `Optimize-Volume` respetando SSD/HDD.
- Generación de reporte JSON con todos los pasos ejecutados.
- Modo `-WhatIf` para previsualizar cambios sin aplicarlos.

## Uso rápido

Abre PowerShell como administrador en Windows 10/11 y ejecuta:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\src\IOPTI-WindowsOptimizer.ps1 -Profile Balanced
```

Para una ejecución completa no interactiva:

```powershell
.\src\IOPTI-WindowsOptimizer.ps1 -Profile Aggressive -CreateRestorePoint -BackupRegistry -RunRepair -OptimizeDrives -CleanTemp -NetworkTweaks -GamingTweaks -PrivacyTweaks
```

Para probar sin cambiar nada:

```powershell
.\src\IOPTI-WindowsOptimizer.ps1 -Profile Balanced -WhatIf
```

## Perfiles

| Perfil | Descripción |
| --- | --- |
| `Safe` | Cambios conservadores: limpieza, reparaciones básicas, caché DNS y ajustes de bajo riesgo. |
| `Balanced` | Recomendado: combina rendimiento, privacidad, red, limpieza y gaming sin desactivar funciones críticas. |
| `Aggressive` | Máximo rendimiento: incluye desactivación de servicios opcionales y ajustes más contundentes. Recomendado solo para usuarios avanzados. |

## Recomendaciones

1. Cierra programas abiertos antes de optimizar.
2. Crea un punto de restauración.
3. Ejecuta primero con `-WhatIf` si no conoces el impacto de los cambios.
4. Reinicia Windows al finalizar para aplicar todos los ajustes.
5. Revisa el reporte generado en `reports/`.

## Limitaciones

IOPTI no instala controladores, no modifica BIOS/UEFI, no realiza overclock y no elimina componentes críticos de Windows. Las optimizaciones se centran en ajustes soportados por PowerShell, utilidades nativas de Windows y claves de registro conocidas.
