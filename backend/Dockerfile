# -----------------------------------------
# BACKEND DOCKERFILE
# -----------------------------------------

# Use a lightweight official Python image
FROM python:3.10-slim

# Set the working directory inside the container
WORKDIR /app

# Copy the requirements file first to cache dependencies
COPY requirements.txt .

# Install the Python dependencies securely
RUN pip install --no-cache-dir -r requirements.txt

# Copy the rest of your API source code into the container
COPY . .

# Expose port 8000 for the FastAPI server
EXPOSE 8000

# Command to execute when the container starts
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]