import matplotlib.pyplot as plt
import numpy as np
from matplotlib.animation import FuncAnimation

# Function to read and parse the data from the text file
def read_particle_data(file_path):
    with open(file_path, 'r') as file:
        content = file.read()
    
    # Find the first occurrence of double newline
    first_double_newline = content.find('\n\n')
    
    # Count particles up to the first \n\n
    if first_double_newline != -1:
        first_section = content[:first_double_newline].strip()
        N = len([line for line in first_section.split('\n') if line.strip()])
    else:
        # Fallback: count all lines if no double newline found
        N = len([line for line in content.split('\n') if line.strip()])
    
    # Split into lines for processing
    lines = [line for line in content.split('\n') if line.strip()]
    
    # Initialize lists to store the positions
    x_positions = []
    y_positions = []
    z_positions = []
    
    # Iterate over the lines and extract positions
    i = 0
    while i < len(lines) - 1:
        x_iter = []
        y_iter = []
        z_iter = []
        for j in range(N):
            if i >= len(lines) - 1:
                break
            line = lines[i].strip()
            if line:
                values = line.split()
                if len(values) == 3:
                    x, y, z = map(float, values)
                    x_iter.append(x)
                    y_iter.append(y)
                    z_iter.append(z)
            i += 1
        # Only add the iteration if it has exactly N particles
        if len(x_iter) == N and len(y_iter) == N and len(z_iter) == N:
            x_positions.append(x_iter)
            y_positions.append(y_iter)
            z_positions.append(z_iter)
    
    return np.array(x_positions), np.array(y_positions), np.array(z_positions)

# Function to animate the particle positions in 3D over time
def animate_particle_positions(x_positions, y_positions, z_positions):
    fig = plt.figure()
    ax = fig.add_subplot(111, projection='3d')
    
    # Initialize scatter plot
    scatter = ax.scatter(x_positions[0], y_positions[0], z_positions[0])
    
    ax.set_xlabel('X')
    ax.set_ylabel('Y')
    ax.set_zlabel('Z')
    
    # Update function for animation
    def update(frame):
        scatter._offsets3d = (x_positions[frame], y_positions[frame], z_positions[frame])
        return scatter,
    
    # Create animation
    _ = FuncAnimation(fig, update, frames=range(len(x_positions)), interval=100, blit=False)
    
    plt.show()

# Main function
def main():
    file_path = 'particles.txt'  # Replace with the path to your text file
    x_positions, y_positions, z_positions = read_particle_data(file_path)
    animate_particle_positions(x_positions, y_positions, z_positions)

if __name__ == "__main__":
    main()