#include <Sparki.h>

void setup() {
  sparki.RGB(RGB_RED);
  // El módulo Bluetooth de Sparki está conectado a Serial1
  Serial1.begin(9600);
  
  sparki.clearLCD();
  sparki.print("Bluetooth Listo");
  sparki.updateLCD();
  
  sparki.RGB(RGB_GREEN);
  sparki.beep();
}

void loop() {
  if (Serial1.available() > 0) {
    char command = Serial1.read();

    sparki.clearLCD();
    sparki.print("Cmd: ");
    sparki.println(command);
    sparki.updateLCD();

    switch(command) {
      case 'F': // Forward
        sparki.moveForward();
        break;
      case 'B': // Backward
        sparki.moveBackward();
        break;
      case 'L': // Left
        sparki.moveLeft();
        break;
      case 'R': // Right
        sparki.moveRight();
        break;
      case 'S': // Stop
        sparki.moveStop();
        break;
      case 'O': // Open gripper
        sparki.gripperOpen();
        break;
      case 'C': // Close gripper
        sparki.gripperClose();
        break;
      case '1': // Beep
        sparki.beep();
        break;
    }
  }
}
