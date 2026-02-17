from PIL import Image, ImageDraw

def create_placeholder_icon():
    # Create a 1024x1024 image with blue background #135BEC
    img = Image.new('RGB', (1024, 1024), color='#135BEC')
    
    # Draw a white 'M' in the center
    d = ImageDraw.Draw(img)
    # Simple rectangle for document paper
    d.rectangle([300, 200, 724, 824], fill='white')
    # Blue 'M' shape
    d.polygon([(350, 400), (350, 700), (450, 700), (450, 500), (512, 600), (574, 500), (574, 700), (674, 700), (674, 400), (512, 550)], fill='#135BEC')
    
    img.save('assets/icon/app_icon.png')
    print("Placeholder icon created at assets/icon/app_icon.png")

if __name__ == "__main__":
    create_placeholder_icon()
