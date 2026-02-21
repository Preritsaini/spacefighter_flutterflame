from PIL import Image
import glob
import os

def remove_black_bg(file_path):
    print(f"Processing {file_path}...")
    try:
        img = Image.open(file_path).convert("RGBA")
        data = img.getdata()
        
        new_data = []
        for item in data:
            # If the pixel is very dark (close to black), make it transparent
            if item[0] < 20 and item[1] < 20 and item[2] < 20:
                new_data.append((0, 0, 0, 0)) # Transparent
            else:
                new_data.append(item)
                
        img.putdata(new_data)
        
        # Optionally crop the image to its bounding box to remove excess transparency
        bbox = img.getbbox()
        if bbox:
            img = img.crop(bbox)
            
        img.save(file_path)
        print(f"Stripped background for {file_path}")
    except Exception as e:
        print(f"Error processing {file_path}: {e}")

# Process only the new ship images
for file in glob.glob("assets/images/ship_*.png"):
    remove_black_bg(file)
