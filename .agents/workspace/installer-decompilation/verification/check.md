# Control de Installer

Desde la raíz ejecutar bash .agents/workspace/installer-decompilation/scripts/regenerate.sh. Se compara el informe completo, incluidas huellas por token. Validar ambas extracciones privadas con python3 -B .agents/tools/check_context.py --private. Cada ejecución crea un destino privado nuevo. No publicar los archivos generados.
