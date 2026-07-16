# Sistema de Entrada/Salida mediante Interrupciones (Motorola 68000)

Este repositorio contiene la implementación completa en lenguaje ensamblador del microprocesador **Motorola 68000 (M68k)** para un sistema de Entrada/Salida (E/S) no bloqueante impulsado por interrupciones, utilizando el controlador de líneas serie **DUART MC68681** en el simulador BSVC.

*(Nota: Por motivos de derechos de autor académicos de la universidad y para cumplir de manera estricta con las normativas contra el plagio de futuros estudiantes, el documento oficial con el enunciado detallado no se ha subido a este repositorio).*

## 🛠️ Arquitectura del Proyecto y Funcionamiento
El sistema proporciona una interfaz de comunicación serie no bloqueante mediante la gestión eficiente de búfferes circulares (de 2000 bytes por línea). En lugar de realizar esperas activas (polling), el procesador aprovecha el sistema de interrupciones de nivel 4 para atender la recepción y transmisión de caracteres en segundo plano.

El núcleo del proyecto consta de:
1. **Búfferes Internos**: Estructuras de datos dinámicas encargadas de almacenar temporalmente los caracteres recibidos o pendientes de transmitir de las líneas serie A y B.
2. **Manejo de Concurrencia**: Control de secciones críticas entre el hilo principal del programa y la rutina de tratamiento de interrupciones para asegurar la integridad de los datos (evitando condiciones de carrera, pérdida de caracteres o duplicados).

## 📁 Subrutinas Diseñadas e Implementadas
* **`INIT`**: Inicializa las dos líneas serie de la DUART a una velocidad de 38400 bits/s, configura el formato a 8 bits por carácter, establece el vector de interrupción en la dirección correspondiente y arranca los búfferes internos.
* **`SCAN`**: Recupera de forma no bloqueante un bloque de caracteres del buffer de recepción asociado a la línea seleccionada mediante llamadas controladas a `LEECAR`.
* **`PRINT`**: Encola caracteres en el buffer de transmisión de forma no bloqueante a través de `ESCCAR` y activa las interrupciones de transmisión si el canal está libre.
* **`RTI` (Rutina de Tratamiento de Interrupción)**: El manejador de bajo nivel que identifica la causa de la interrupción (recepción o transmisión de la línea A o B), procesa los datos y gestiona casos especiales como colas llenas o vaciado de búfferes.

## 💻 Herramientas Utilizadas
* Ensamblador **68kasm**
* Simulador de hardware **BSVC** (Entorno virtual con procesador MC68000, memoria RAM y DUART MC68681)
