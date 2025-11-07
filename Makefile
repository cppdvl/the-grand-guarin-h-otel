.PHONY: all clean

CXX = g++
CXXFLAGS = -std=c++17 -Wall -Wextra -I/usr/local/include
LDFLAGS = -L/usr/local/lib -lopentelemetry_trace -lopentelemetry_exporter_otlp_http \
          -lopentelemetry_otlp_recordable -lopentelemetry_resources \
          -lopentelemetry_common -lcurl -lprotobuf -pthread

TARGET = trace-generator
SOURCE = trace-generator.cpp

all: $(TARGET)

$(TARGET): $(SOURCE)
	$(CXX) $(CXXFLAGS) -o $(TARGET) $(SOURCE) $(LDFLAGS)
	@echo ""
	@echo "Build successful!"
	@echo "Run with: ./$(TARGET)"
	@echo ""

clean:
	rm -f $(TARGET)
	@echo "Cleaned build artifacts"
