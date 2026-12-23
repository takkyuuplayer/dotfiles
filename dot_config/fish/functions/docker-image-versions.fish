function docker-image-versions
    curl -s "https://registry.hub.docker.com/v2/repositories/$argv[1]/tags/" | jq "." | grep name | sort
end
