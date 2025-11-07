#include <iostream>
#include <thread>
#include <chrono>
#include <random>
#include "opentelemetry/exporters/otlp/otlp_http_exporter_factory.h"
#include "opentelemetry/exporters/otlp/otlp_http_exporter_options.h"
#include "opentelemetry/sdk/trace/simple_processor_factory.h"
#include "opentelemetry/sdk/trace/tracer_provider_factory.h"
#include "opentelemetry/trace/provider.h"
#include "opentelemetry/sdk/resource/resource.h"
#include "opentelemetry/sdk/resource/semantic_conventions.h"

namespace trace = opentelemetry::trace;
namespace trace_sdk = opentelemetry::sdk::trace;
namespace otlp = opentelemetry::exporter::otlp;
namespace resource = opentelemetry::sdk::resource;

// Initialize OpenTelemetry with OTLP exporter
void initTracer() {
  // Configure OTLP HTTP exporter
  otlp::OtlpHttpExporterOptions opts;
  opts.url = "http://localhost:4318/v1/traces";

  // Create exporter
  auto exporter = otlp::OtlpHttpExporterFactory::Create(opts);

  // Create span processor
  auto processor = trace_sdk::SimpleSpanProcessorFactory::Create(std::move(exporter));

  // Create resource with service name
  auto resource_attributes = resource::ResourceAttributes{
    {resource::SemanticConventions::kServiceName, "trace-generator"},
    {resource::SemanticConventions::kServiceVersion, "1.0.0"}
  };
  auto resource = resource::Resource::Create(resource_attributes);

  // Create tracer provider
  std::shared_ptr<trace::TracerProvider> provider =
    trace_sdk::TracerProviderFactory::Create(std::move(processor), resource);

  // Set global tracer provider
  trace::Provider::SetTracerProvider(provider);

  std::cout << "OpenTelemetry tracer initialized\n";
  std::cout << "Sending traces to: http://localhost:4318/v1/traces\n";
  std::cout << "\n";
}

// Generate random operation name
std::string getRandomOperation() {
  static std::vector<std::string> operations = {
    "http-request",
    "database-query",
    "cache-lookup",
    "api-call",
    "file-read",
    "authentication",
    "authorization",
    "data-processing"
  };

  static std::random_device rd;
  static std::mt19937 gen(rd());
  static std::uniform_int_distribution<> dis(0, operations.size() - 1);

  return operations[dis(gen)];
}

// Generate random duration (50-500ms)
int getRandomDuration() {
  static std::random_device rd;
  static std::mt19937 gen(rd());
  static std::uniform_int_distribution<> dis(50, 500);
  return dis(gen);
}

// Generate a sample trace with multiple spans
void generateTrace() {
  auto tracer = trace::Provider::GetTracerProvider()->GetTracer("trace-generator");

  // Start root span
  auto root_span = tracer->StartSpan("process-request");
  auto root_scope = trace::Scope(root_span);

  std::cout << "Generated trace: " << root_span->GetContext().trace_id().ToHex() << "\n";

  // Simulate root operation
  std::this_thread::sleep_for(std::chrono::milliseconds(getRandomDuration()));

  // Create child spans
  for (int i = 0; i < 3; i++) {
    std::string operation = getRandomOperation();
    auto child_span = tracer->StartSpan(operation);
    auto child_scope = trace::Scope(child_span);

    // Add some attributes
    child_span->SetAttribute("operation.index", i + 1);
    child_span->SetAttribute("operation.type", operation);

    // Simulate operation
    int duration = getRandomDuration();
    std::this_thread::sleep_for(std::chrono::milliseconds(duration));

    child_span->End();
  }

  root_span->End();

  std::cout << "  └─ Spans created: 4 (1 root + 3 children)\n";
  std::cout << "\n";
}

int main() {
  std::cout << "========================================\n";
  std::cout << "  OpenTelemetry Trace Generator\n";
  std::cout << "========================================\n";
  std::cout << "\n";

  // Initialize tracer
  initTracer();

  std::cout << "Generating traces every 2 seconds...\n";
  std::cout << "Press Ctrl+C to stop\n";
  std::cout << "\n";
  std::cout << "View traces in Grafana:\n";
  std::cout << "  1. Open http://<linux-ip>:3000\n";
  std::cout << "  2. Go to Explore → Tempo\n";
  std::cout << "  3. Search for service: trace-generator\n";
  std::cout << "\n";
  std::cout << "========================================\n";
  std::cout << "\n";

  // Generate traces continuously
  int count = 0;
  while (true) {
    count++;
    std::cout << "Trace #" << count << ":\n";
    generateTrace();
    std::this_thread::sleep_for(std::chrono::seconds(2));
  }

  return 0;
}
