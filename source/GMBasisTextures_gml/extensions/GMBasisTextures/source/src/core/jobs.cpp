#include "jobs.h"

#include <algorithm>
#include <chrono>
#include <system_error>

namespace gmbasis
{

std::uint64_t Jobs::start(JobPtr job)
{
    job->id = ++last_;
    {
        std::lock_guard<std::mutex> guard(lock_);
        queue_.push_back(job);
    }
    all_[job->id] = job;
    // One thread less than the processor has, at most 3: pages are few
    const unsigned most = std::min(3u, std::max(2u, std::thread::hardware_concurrency()) - 1);
    if (threads_.size() < most)
    {
        try
        {
            threads_.emplace_back([this] { loop(); });
        }
        catch (const std::system_error&)
        {
        }
    }
    if (threads_.empty())
    {
        std::lock_guard<std::mutex> guard(lock_);
        queue_.clear();
        all_.erase(job->id);
        return 0;
    }
    work_.notify_one();
    return job->id;
}

void Jobs::loop()
{
    std::unique_lock<std::mutex> guard(lock_);
    for (;;)
    {
        work_.wait(guard, [this] { return stop_ || !queue_.empty(); });
        if (stop_)
            return;
        JobPtr job = queue_.front();
        queue_.pop_front();
        if (job->dropped)
            continue;
        guard.unlock();
        const auto begin = std::chrono::steady_clock::now();
        job->out.reset(new (std::nothrow) unsigned char[job->outBytes]);
        if (!job->out)
        {
            job->fail.code = OutOfMemory;
            job->fail.message = "not enough memory";
        }
        else
            transcode(job->in.get(), job->inBytes, job->request, job->out.get(), job->outBytes, job->fail);
        job->in.reset();
        job->milliseconds = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - begin).count();
        guard.lock();
        job->done = true;
    }
}

JobPtr Jobs::finished(std::uint64_t id)
{
    const auto it = all_.find(id);
    if (it == all_.end())
        return nullptr;
    std::lock_guard<std::mutex> guard(lock_);
    return it->second->done ? it->second : nullptr;
}

void Jobs::drop(std::uint64_t id)
{
    const auto it = all_.find(id);
    if (it == all_.end())
        return;
    {
        std::lock_guard<std::mutex> guard(lock_);
        it->second->dropped = true;
    }
    all_.erase(it);
}

void Jobs::frame()
{
    std::vector<JobPtr> ended;
    {
        std::lock_guard<std::mutex> guard(lock_);
        for (auto& [id, job] : all_)
            if (job->done && !job->told)
            {
                job->told = true;
                ended.push_back(job);
            }
    }
    std::sort(ended.begin(), ended.end(), [](const JobPtr& a, const JobPtr& b) { return a->id < b->id; });
    for (const JobPtr& job : ended)
        if (all_.count(job->id) != 0 && job->finished)
            job->finished(*job);
}

void Jobs::shutdown()
{
    {
        std::lock_guard<std::mutex> guard(lock_);
        stop_ = true;
        queue_.clear();
    }
    work_.notify_all();
    for (std::thread& t : threads_)
        t.join();
    threads_.clear();
    all_.clear();
    stop_ = false;
}

} // namespace gmbasis
