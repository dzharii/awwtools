#ifndef AWW_STUFF_HPP
#define AWW_STUFF_HPP

#include <string>
#include <vector>

#include "aww-common.hpp"
#include "clip.h"

namespace aww::internal::aww_stuff {

class aww_stuff_io_dependencies_interface {
public:
  virtual ~aww_stuff_io_dependencies_interface() = default;
};

class aww_stuff_io_dependencies : public aww_stuff_io_dependencies_interface {
public:
};

int aww_stuff_main(const std::vector<std::string>& cmdArgs, aww_stuff_io_dependencies_interface& deps);
} // namespace aww::internal::aww_stuff

#endif
