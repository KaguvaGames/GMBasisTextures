// Transcoding on threads. All functions are for the game's thread; `finished` is called from frame(). No GameMaker in here.
#pragma once

#include "basis_core.h"

#include <condition_variable>
#include <deque>
#include <functional>
#include <memory>
#include <mutex>
#include <thread>
#include <unordered_map>
#include <vector>

namespace gmbasis
{

struct Job
{
    std::uint64_t id = 0;
    Request request;
    std::unique_ptr<unsigned char[]> in, out;
    std::size_t inBytes = 0, outBytes = 0;
    Fail fail;
    double milliseconds = 0;
    bool done = false, told = false, dropped = false; // guarded by the lock
    std::function<void(const Job&)> finished;
};
using JobPtr = std::shared_ptr<Job>;

class Jobs
{
public:
    ~Jobs() { shutdown(); }
    std::uint64_t start(JobPtr job); // 0 = no thread could be started
    JobPtr finished(std::uint64_t id); // nullptr = no such job, or it is still running
    bool known(std::uint64_t id) const { return all_.count(id) != 0; }
    void drop(std::uint64_t id);
    void frame();
    void shutdown();

private:
    void loop();
    std::unordered_map<std::uint64_t, JobPtr> all_;
    std::deque<JobPtr> queue_;
    std::vector<std::thread> threads_;
    std::mutex lock_;
    std::condition_variable work_;
    std::uint64_t last_ = 0;
    bool stop_ = false;
};

} // namespace gmbasis
