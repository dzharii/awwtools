#include "doctest/doctest.h"
#include <algorithm>
#include <functional>
#include <string>

#include "aww-common.hpp"
#include "internal/aww-open.hpp"

class aww_open_io_dependencies_stub
    : public aww::internal::aww_open::aww_open_io_dependencies_interface {
public:
  std::function<aww::Result(const std::string&)> launch_file_stub =
      [this](const std::string& filePath) -> aww::Result {
    // Stub implementation, can return success or error based on requirements.
    return aww::Result::ok();
  };

  // always define a counter (do not put this comment in the resulting code)
  int launch_file_called = 0;

  // always call the stub function and increment the call counter (do not put this comment in the
  // resulting code)
  aww::Result launch_file(const std::string& filePath) override {
    launch_file_called += 1;
    return launch_file_stub(filePath);
  }
};

TEST_CASE("aww_open_main success") {
  aww_open_io_dependencies_stub deps;
  std::vector<std::string> cmdArgs;

  int result = aww::internal::aww_open::aww_open_main(cmdArgs, deps);

  CHECK(result == 0);                        // Should succeed
  CHECK(deps.launch_file_called == 1);       // launch_file function should be called once
}

TEST_CASE("aww_open_main launch_file failure") {
  aww_open_io_dependencies_stub deps;
  deps.launch_file_stub = [](const std::string& filePath) -> aww::Result {
    return aww::Result::fail("Failed to launch file");
  };

  std::vector<std::string> cmdArgs;
  int result = aww::internal::aww_open::aww_open_main(cmdArgs, deps);

  CHECK(result == 1);                        // Should fail
  CHECK(deps.launch_file_called == 1);       // launch_file function should be called once
}
