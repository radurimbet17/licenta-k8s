Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-24.04"
  # Dezactivăm synced folder pentru a evita erorile de VirtualBox Guest Additions
  config.vm.synced_folder ".", "/vagrant", disabled: true

  nodes = [
    { name: "k8s-cp", ip: "192.168.56.10", cpus: 2, mem: 3072 },
    { name: "k8s-w1", ip: "192.168.56.11", cpus: 2, mem: 2560 },
    { name: "k8s-w2", ip: "192.168.56.12", cpus: 2, mem: 2560 }
  ]

  nodes.each do |node|
    config.vm.define node[:name] do |vm|
      vm.vm.hostname = node[:name]
      vm.vm.network "private_network", ip: node[:ip]

      vm.vm.provider "virtualbox" do |vb|
        vb.name = node[:name]
        vb.cpus = node[:cpus]
        vb.memory = node[:mem]
        vb.gui = false
        # Previne pierderea DNS în VM când schimbi rețeaua Wi-Fi pe laptop
        vb.customize ["modifyvm", :id, "--natdnshostresolver1", "on"]
      end

      vm.vm.provision "shell", path: "scripts/common.sh", args: [node[:ip]]
    end
  end
end