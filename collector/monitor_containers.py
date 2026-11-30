"""Collect one snapshot of Knowledge Hub containers and submit it to the API."""
import os
import sys
import docker
import requests

API_URL = os.getenv('BACKEND_API_URL', 'http://backend:5000').rstrip('/')
PROJECT = os.getenv('COLLECTOR_PROJECT', 'apppy')
SERVICES = {'frontend', 'backend', 'database'}


def cpu_percent(stats):
    current = stats.get('cpu_stats', {})
    previous = stats.get('precpu_stats', {})
    cpu = current.get('cpu_usage', {}).get('total_usage')
    pre_cpu = previous.get('cpu_usage', {}).get('total_usage')
    system = current.get('system_cpu_usage')
    pre_system = previous.get('system_cpu_usage')
    cores = current.get('online_cpus') or len(current.get('cpu_usage', {}).get('percpu_usage') or [])
    if None in (cpu, pre_cpu, system, pre_system) or not cores:
        return None
    if system <= pre_system or cpu < pre_cpu:
        return None
    return (cpu - pre_cpu) / (system - pre_system) * cores * 100


def memory_mib(stats):
    memory = stats.get('memory_stats', {})
    usage = memory.get('usage')
    if usage is None:
        return None
    # Raw cgroup memory usage, including cache; not Docker CLI's adjusted usage.
    return usage / (1024 ** 2)


def measurements(container):
    state = container.attrs.get('State', {})
    running = bool(state.get('Running'))
    yield 'container_running', int(running)
    health = state.get('Health', {}).get('Status')
    if health in ('healthy', 'unhealthy'):
        yield 'container_health', int(health == 'healthy')
    if running:
        stats = container.stats(stream=False)
        cpu = cpu_percent(stats)
        memory = memory_mib(stats)
        if cpu is not None:
            yield 'container_cpu_percent', round(cpu, 2)
        if memory is not None:
            yield 'container_memory_mib', round(memory, 2)


def main():
    client = docker.from_env(timeout=15)
    failures = 0
    count = 0
    seen = set()
    try:
        containers = client.containers.list(all=True, filters={'label': f'com.docker.compose.project={PROJECT}'})
        for container in containers:
            service = container.labels.get('com.docker.compose.service')
            if service not in SERVICES:
                continue
            seen.add(service)
            try:
                for metric, value in measurements(container):
                    payload = {'hostname': container.name[:100], 'metric': metric, 'value': value}
                    response = requests.post(f'{API_URL}/metrics', json=payload, timeout=10)
                    response.raise_for_status()
                    if response.status_code != 201:
                        raise RuntimeError(f'Unexpected API status {response.status_code}')
                    count += 1
                    print(f'{container.name}: {metric} = {value} (stored)', flush=True)
            except (docker.errors.DockerException, requests.RequestException, RuntimeError) as error:
                failures += 1
                print(f'{container.name}: collection failed: {error}', file=sys.stderr)
        missing = SERVICES - seen
        if missing:
            print('Missing services: ' + ', '.join(sorted(missing)), file=sys.stderr)
            failures += 1
        print(f'Stored {count} measurements; failures: {failures}')
        return 1 if failures or not count else 0
    finally:
        client.close()


if __name__ == '__main__':
    sys.exit(main())
