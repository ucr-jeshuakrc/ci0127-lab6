pandoc .\reporte_rendered.md `
  --from markdown `
  --to html5 `
  --standalone `
  --css .\print.css `
  --output .\reporte.html