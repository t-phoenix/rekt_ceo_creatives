#!/bin/bash

# Meme Template Optimization Script
# Handles portrait and landscape while preserving aspect ratios
# Maintains folder structure from original directory

ORIGINAL_DIR="original"
OUTPUT_DIR="optimized"
MAX_DIMENSION=1200
QUALITY=85
THUMB_SIZE=300

echo "🎨 Starting meme template optimization..."
echo "📁 Source: $ORIGINAL_DIR"
echo "📁 Output: $OUTPUT_DIR"

# Create base output directories
mkdir -p "$OUTPUT_DIR/templates"
mkdir -p "$OUTPUT_DIR/thumbnails"
mkdir -p "$OUTPUT_DIR/webp"

# Initialize counters
total_files=0
optimized_files=0
original_size=0
optimized_size=0
errors=0

# Function to create output subdirectories
create_output_dirs() {
    local relative_path="$1"
    mkdir -p "$OUTPUT_DIR/templates/$relative_path"
    mkdir -p "$OUTPUT_DIR/thumbnails/$relative_path"
    mkdir -p "$OUTPUT_DIR/webp/$relative_path"
}

# Process each image while maintaining folder structure
find "$ORIGINAL_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) | while read -r file; do
    # Get relative path from original directory
    relative_path=$(dirname "$file" | sed "s|^$ORIGINAL_DIR/||")
    filename=$(basename "$file")
    name_no_ext="${filename%.*}"
    
    # Create output subdirectories if they don't exist
    if [ -n "$relative_path" ]; then
        create_output_dirs "$relative_path"
    fi
    
    echo "🖼️  Processing: $relative_path/$filename"
    
    # Get original file size
    if [[ "$OSTYPE" == "darwin"* ]]; then
        file_size=$(stat -f%z "$file")
    else
        file_size=$(stat -c%s "$file")
    fi
    
    # Get original dimensions
    dimensions=$(magick identify -format "%wx%h" "$file" 2>/dev/null)
    
    if [ $? -ne 0 ]; then
        echo "❌ Error reading: $filename"
        ((errors++))
        continue
    fi
    
    width=$(echo "$dimensions" | cut -d'x' -f1)
    height=$(echo "$dimensions" | cut -d'x' -f2)
    
    echo "   📐 Original: ${width}x${height} ($(( file_size / 1024 ))KB)"
    
    # Determine output paths based on relative path
    if [ -n "$relative_path" ]; then
        template_output="$OUTPUT_DIR/templates/$relative_path/$filename"
        thumbnail_output="$OUTPUT_DIR/thumbnails/$relative_path/$filename"
        webp_output="$OUTPUT_DIR/webp/$relative_path/${name_no_ext}.webp"
    else
        template_output="$OUTPUT_DIR/templates/$filename"
        thumbnail_output="$OUTPUT_DIR/thumbnails/$filename"
        webp_output="$OUTPUT_DIR/webp/${name_no_ext}.webp"
    fi
    
    # Optimize main template (preserving aspect ratio)
    magick "$file" \
        -resize "${MAX_DIMENSION}x${MAX_DIMENSION}>" \
        -quality $QUALITY \
        -strip \
        -define jpeg:optimize-coding=true \
        -define png:compression-level=9 \
        "$template_output" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        # Create thumbnail
        magick "$file" \
            -resize "${THUMB_SIZE}x${THUMB_SIZE}>" \
            -quality 80 \
            -strip \
            "$thumbnail_output" 2>/dev/null
        
        # Create WebP version
        magick "$file" \
            -resize "${MAX_DIMENSION}x${MAX_DIMENSION}>" \
            -quality $QUALITY \
            -strip \
            "$webp_output" 2>/dev/null
        
        # Get optimized file size
        if [[ "$OSTYPE" == "darwin"* ]]; then
            new_size=$(stat -f%z "$template_output")
        else
            new_size=$(stat -c%s "$template_output")
        fi
        
        new_dimensions=$(magick identify -format "%wx%h" "$template_output")
        reduction=$(( (file_size - new_size) * 100 / file_size ))
        
        echo "   ✅ Optimized: $new_dimensions ($(( new_size / 1024 ))KB, -${reduction}%)"
        
        ((optimized_files++))
        original_size=$((original_size + file_size))
        optimized_size=$((optimized_size + new_size))
    else
        echo "   ❌ Failed to optimize: $filename"
        ((errors++))
    fi
    
    ((total_files++))
done

# Summary report
echo ""
echo "📊 OPTIMIZATION SUMMARY"
echo "======================="
echo "📄 Total files processed: $total_files"
echo "✅ Successfully optimized: $optimized_files"  
echo "❌ Errors: $errors"
echo "📉 Original size: $(( original_size / 1024 / 1024 ))MB"
echo "📈 Optimized size: $(( optimized_size / 1024 / 1024 ))MB"

if [ $original_size -gt 0 ]; then
    overall_reduction=$(( (original_size - optimized_size) * 100 / original_size ))
    echo "🎯 Total reduction: $(( (original_size - optimized_size) / 1024 / 1024 ))MB (-${overall_reduction}%)"
fi

echo ""
echo "📁 Output structure:"
echo "   templates/ - Main optimized images (maintains folder structure)"
echo "   thumbnails/ - Small preview images (maintains folder structure)"  
echo "   webp/ - Modern format versions (maintains folder structure)"
