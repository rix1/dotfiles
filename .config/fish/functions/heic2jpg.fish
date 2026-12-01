function heic2jpg --description 'Convert HEIC images to JPG beside them (quality 65 by default)'
    argparse h/help 'q/quality=!_validate_int --min 1 --max 100' -- $argv
    or return

    if set -q _flag_help
        echo "usage: heic2jpg [-q QUALITY] [FILE.heic ...]"
        echo "Without files, converts every .heic/.HEIC in the current directory."
        return 0
    end

    set -l quality 65
    set -q _flag_quality; and set quality $_flag_quality

    set -l files $argv
    if test (count $files) -eq 0
        set files *.heic *.HEIC
    end
    if test (count $files) -eq 0
        echo "heic2jpg: no .heic files here" >&2
        return 1
    end

    set -l failed 0
    for file in $files
        set -l out (string replace -ri '\.hei[cf]$' '' -- $file).jpg
        if magick $file -auto-orient -quality $quality $out
            echo "$file → $out"
        else
            set failed (math $failed + 1)
        end
    end
    test $failed -eq 0
end
