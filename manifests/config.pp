class jenkins2::config {

  $plugin_dir        = $jenkins2::plugin_dir
  $plugin_parent_dir = $jenkins2::params::plugin_parent_dir

  if (!defined(File[$plugin_dir])) {
    file {[$plugin_parent_dir, $plugin_dir]:
      ensure => directory,
      owner  => $jenkins2::params::user,
      group  => $jenkins2::params::group,
    }
  }

  file{'jenkins_defaults_configuration':
    ensure  => present,
    content => template("${module_name}/jenkins_defaults.erb"),
    path    => $jenkins2::params::config_file_defaults,
    owner   => $jenkins2::params::user,
    group   => $jenkins2::params::group,
    mode    => '0644',
  }

  file{'jenkins_jenkins.model.JenkinsLocationConfiguration':
    ensure  => present,
    content => template("${module_name}/jenkins.model.JenkinsLocationConfiguration.xml.erb"),
    path    => "${jenkins2::params::config_path}/jenkins.model.JenkinsLocationConfiguration.xml",
    owner   => $jenkins2::params::user,
    group   => $jenkins2::params::group,
    mode    => '0644',
    backup  => true
  }

  $jenkins2_install_state_name_changes = [
    "defnode ien installStateName ''",
    "set \$ien/#text RUNNING"
  ]

  augeas{'jenkins2_install_state_name' :
    incl    => "${jenkins2::params::config_path}/config.xml",
    context => "/files/${jenkins2::params::config_path}/config.xml/hudson",
    lens    => 'Xml.lns',
    changes => $jenkins2_install_state_name_changes,
    notify  => Service[$jenkins2::params::service]
  }

  if $jenkins2::ssl {
    file {'jenkins_keystore':
      ensure => present,
      source => $jenkins2::keystore,
      path   => "${jenkins2::params::config_path}/.keystore",
      owner  => $jenkins2::params::user,
      group  => $jenkins2::params::group,
      mode   => '0644',
    }
  }

  # El init.d del paquete deb comprueba la version de Java con un sed que, con
  # versiones de 4 cifras (21.0.13.0.3), saca "21.0.130" y aborta el arranque.
  # Se deja que coja solo la version principal ("21"), que la lista
  # JAVA_ALLOWED_VERSIONS acepta. Arreglado a mano en hidra el 2026-11-11.
  file_line{'jenkins_initd_java_version':
    path  => '/etc/init.d/jenkins',
    match => '^JAVA_VERSION=',
    line  => 'JAVA_VERSION=$($JAVA -version 2>&1 | sed -n "s/.* version \"\([0-9]*\).*/\1/p")',
  }
}
