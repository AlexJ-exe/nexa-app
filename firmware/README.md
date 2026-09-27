# Firmware para Microcontroladores (Universal Hardware Dashboard)

Esta carpeta contiene el firmware de soporte y los intérpretes de reglas para dispositivos de hardware compatibles.

## Módulos
* `/esp32_rule_vm/`: Firmware C++ para ESP32 con intérprete de reglas en bytecode (~12-14 bytes/regla), soporte JSON-RPC y OTA.
* `/arduino_uno_kv/`: Sketch base en C++ para Arduino UNO/Nano con soporte de protocolo KV/CSV (`JOY_X:128`) y confirmación de comandos mediante ACK + número de secuencia.
