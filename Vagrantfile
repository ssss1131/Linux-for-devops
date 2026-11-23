require "json"

CONFIG = JSON.parse(File.read(File.join(__dir__, "nodes.json")))

Vagrant.configure("2") do |config|
  config.vm.box = CONFIG["box"]
  config.vm.box_check_update = false

  CONFIG["nodes"].each do |node|
    config.vm.define node["name"] do |vm|
      vm.vm.hostname = node["name"]
      vm.vm.network "private_network", ip: node["ip"]
      node["ports"].each do |port|
        vm.vm.network "forwarded_port", guest: port["guest"], host: port["host"]
      end

      vm.vm.provider "virtualbox" do |vb|
        vb.name = node["name"]
        vb.cpus = node["cpus"]
        vb.memory = node["memory"]
        vb.linked_clone = true
      end

      vm.vm.provision "shell", path: node["bootstrap"]
    end
  end
end
