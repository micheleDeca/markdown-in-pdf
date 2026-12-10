@echo off
rem Trascina uno o piu file .md su questo file per creare i PDF.
if "%~1"=="" (
  echo Trascina un file .md su crea_pdf.bat, oppure: python md2pdf.py documento.md
  pause
  exit /b
)
python "%~dp0md2pdf.py" %*
pause
