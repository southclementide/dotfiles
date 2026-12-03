{ pkgs, config, ... }:
let
  # OCR languages: Vietnamese, German, Simplified Chinese, English.
  # Default tesseract ships every language (~1 GiB); keep only what I read.
  # Order matters: earlier languages win ties. Tested on mixed text, this order
  # keeps Vietnamese/German diacritics and still reads English diagrams well.
  ocrLanguages = [ "vie" "deu" "chi_sim" "eng" ];
  # "osd" (orientation/script detection) is not a language but ocrmypdf needs it.
  tesseract = pkgs.tesseract.override { enableLanguages = ocrLanguages ++ [ "osd" ]; };
  # Scanned PDF -> searchable PDF or .txt; reuse the trimmed tesseract.
  ocrmypdf = pkgs.python3Packages.toPythonApplication
    (pkgs.python3Packages.ocrmypdf.override { inherit tesseract; });
in
{
  home.packages = with pkgs; [
    ast-grep
    # rga's built-in pandoc adapter (.ipynb, .html, .docx, .epub) needs pandoc on PATH
    pandoc
  ] ++ [ tesseract ocrmypdf ];

  programs.ripgrep-all = {
    enable = true;
    # OCR images so `rga` can search text inside screenshots and diagrams.
    # rga caches the output, so each image is OCR'd only once.
    custom_adapters = [
      {
        name = "tesseract";
        # Part of rga's cache key: bump it when the languages or args change.
        version = 3;
        description = "OCR images with tesseract";
        extensions = [ "png" "jpg" "jpeg" "webp" "tif" "tiff" "bmp" ];
        mimetypes = null;
        binary = "${tesseract}/bin/tesseract";
        # preserve_interword_spaces=1 stops tesseract putting spaces between
        # Chinese characters, which would break searches like `rga 网络`.
        args = [
          "-l" (builtins.concatStringsSep "+" ocrLanguages)
          "-c" "preserve_interword_spaces=1"
          "-" "-"
        ];
        disabled_by_default = false;
      }
    ];
  };

  # Tesseract config for ocrmypdf (`--tesseract-config ~/.config/tesseract/ocr.cfg`),
  # same CJK spacing fix as the rga adapter above.
  xdg.configFile."tesseract/ocr.cfg".text = ''
    preserve_interword_spaces 1
  '';

  programs.mpv = {
    enable = true;
    scripts = [ pkgs.mpvScripts.uosc ];
  };
}
