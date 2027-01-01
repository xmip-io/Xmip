//! The technologies this build of `xmip-service` linked, handed to the node
//! it starts (`runtime::linked::Linked`). The site it was built for
//! decides which (ADR-0015, amendment 2026-10-01): each is a feature of this
//! crate, set by `Build-XmipService` from the site's target, roles and
//! technologies, and the node takes only what its
//! configuration names; a Location naming one this build left out is refused
//! as the node starts.
//!
//! Transports, and the engines and key stores of an embedded Storage node:
//! a node declaring the storage role, its own Storage node, opens Xmip
//! Storage over `RocksDB`,
//! the runtime database's one engine (ADR-0015 and ADR-0018, amendments
//! 2026-10-01), and `SQLite`, the administration database's, which the
//! storage role builds (`deploy/profile/role/storage.toml`), sealed under a
//! key store this build carries; one built without either engine, or
//! naming a key store it left out, is refused as it starts
//! (`runtime::storage`).
//!
//! The identify technologies whose claim a linked transport carries, with
//! no configuration (ADR-0019 clause 5, ADR-0050 section 3): a TLS peer
//! certificate, a bearer token's subject, an API key, a Basic credential's
//! user, the socket peer. Every Stream reaches the first gate with what its
//! transport observed and its headers, and its claim is recorded with its
//! layer and how it was established.
//!
//! The authenticate and authorize technologies, each set up by what the
//! node's configuration says (ADR-0068): `circumstance`, a drop folder's
//! implied identity, which every build carries, for a Receive Location
//! whose `accept.mechanism` names it (the owner, 2026-10-19); `mutual-tls`,
//! which records what a transport's handshake proved, for a Receive
//! Location whose `accept.mechanism` names it — the handshake terminated by
//! tcp with the node's `[provision.receive]` certificate; and `location`,
//! which admits at each Receive Location the node starts what that
//! Location's `accept` declares it takes, its Parties narrowed at
//! authentication (ADR-0019 clause 1), and at each Send Location the node
//! starts what reached it (the owner, 2026-10-19). A Stream any gate
//! refuses is refused, and the attempt refused at authentication is
//! audited with the claim it carried (ADR-0013 clause 1).
//!
//! The route technologies, each the source a Subscription filter's prefix
//! names (ADR-0046): `content`, where the site links it, reads a path into
//! the Message's first section in the path languages the build links —
//! `edi`, a segment, element and component of an EDIFACT or X12
//! interchange — so a filter routes by what the document says,
//! `"message.edi(\"UNH/2/1\")" = 'ORDERS'`, as the real world does (the owner,
//! 2026-11-10; ADR-0046, amendment 2026-11-11). A property with no prefix is
//! the context's, which every node reads.
//!
//! The retry guard, with the `resilience` feature every role that sends
//! carries: each Send Port stating `retry` is given it as the node starts,
//! and it decides whether and when a send that failed is tried again
//! (ADR-0048, amendment 2026-11-14).

mod authenticate;

use audit::program_audit::ProgramAudit;
#[cfg(feature = "identity")]
use identity::identify::TransportIdentifier;
use runtime::linked::{
    Linked, LinkedArchive, LinkedEngine, LinkedKeyStore, LinkedTransport, LocationPolicy,
};

/// What this build carries, and the audit an operator's act on a
/// Subscription is recorded in.
pub(crate) fn linked(audit: &ProgramAudit) -> Linked {
    authenticate::authenticating(Linked {
        transports: transports(),
        #[cfg(feature = "receive-contracts")]
        contracts: standard_units::validate::FACTORIES,
        #[cfg(feature = "receive-contracts")]
        promotion: Some(&standard_units::paths::PROMOTE_UNIT),
        #[cfg(feature = "receive-contracts")]
        demotion: Some(&standard_units::paths::DEMOTE_UNIT),
        #[cfg(feature = "receive-contracts")]
        prepares: standard_units::protection::UNITS,
        #[cfg(feature = "receive-contracts")]
        transforms: standard_units::stylesheet::UNITS,
        sources: sources(),
        engine: engine(),
        administration: administration(),
        key_stores: key_stores(),
        archives: archives(),
        #[cfg(feature = "identity")]
        transport_identifiers: transport_identifiers(),
        location_policies: location_policies(),
        #[cfg(feature = "resilience")]
        retry: Some(retry),
        audit: Some(audit.clone()),
        ..Linked::default()
    })
}

/// The retry guard this build carries, as a Send Port's `retry` is built:
/// `tries` in all, `backoff` after each that failed, flat (ADR-0048,
/// amendment 2026-11-14).
#[cfg(feature = "resilience")]
fn retry(tries: u32, backoff: std::time::Duration) -> Box<dyn resilience::Guard> {
    Box::new(retry::Retry::new(tries, backoff))
}

/// The policies this build sets up from the Locations a node starts.
pub(crate) fn location_policies() -> Vec<LocationPolicy> {
    vec![
        #[cfg(feature = "identity-location")]
        location,
    ]
}

/// The `location` policy (ADR-0050 section 5): each Receive Location the
/// node starts admits what its `accept` declares it takes — the mechanisms
/// it authenticates, narrowed to the Parties it names — and anyone those
/// authenticate; and each Send Location the node starts admits what reached
/// it (the owner, 2026-10-19: *the `location` policy also admits each Send
/// Location the node starts, as it admits Receive Locations*). A Location's
/// hours and the identities it admits by value have no key in a node's
/// configuration yet.
#[cfg(feature = "identity-location")]
fn location(started: runtime::linked::Started<'_>) -> Box<dyn identity::authorize::Authorizer> {
    use identity_location::{Admission, LocationPolicy};
    let receive = started
        .receive
        .iter()
        .map(|gate| Admission::receive(&gate.location));
    let send = started
        .send
        .iter()
        .map(|location| Admission::send(&location.name));
    Box::new(
        receive
            .chain(send)
            .fold(LocationPolicy::new(), |policy, admission| {
                policy.admit(admission.anyone())
            }),
    )
}

/// The route technologies this build carries, each where the site links it:
/// what a Message knows of itself, the contract it is held to, a pattern
/// over what is read, and `content`, over the path languages the build links — the source and its
/// languages made where they are made once,
/// `route_content::ContentSource::linked`.
pub(crate) fn sources() -> Vec<Box<dyn route::Source>> {
    vec![
        #[cfg(feature = "route-content")]
        Box::new(route_content::ContentSource::linked()),
        #[cfg(feature = "route-contract")]
        Box::new(route_contract::ContractSource),
        #[cfg(feature = "route-metadata")]
        Box::new(route_metadata::MetadataSource),
        #[cfg(feature = "route-regex")]
        Box::new(route_regex::RegexSource),
    ]
}

/// The runtime database's engine, where this build carries it.
#[cfg_attr(
    feature = "persist-rocksdb",
    expect(
        clippy::unnecessary_wraps,
        reason = "a build without persist-rocksdb carries no engine"
    )
)]
pub(crate) fn engine() -> Option<LinkedEngine> {
    cfg_select! {
        feature = "persist-rocksdb" => {
            Some(LinkedEngine::new(configure::store::ENGINE, |place| {
                Ok(Box::new(rocksdb::RocksDb::open(place)?))
            }))
        }
        _ => None,
    }
}

/// The administration database's engine, where this build carries it.
#[cfg_attr(
    feature = "persist-sqlite",
    expect(
        clippy::unnecessary_wraps,
        reason = "a build without persist-sqlite carries no administration database"
    )
)]
pub(crate) fn administration() -> Option<LinkedEngine> {
    cfg_select! {
        feature = "persist-sqlite" => Some(LinkedEngine::new(
            runtime::storage::ADMINISTRATION,
            |place| Ok(Box::new(sqlite::Sqlite::open(place)?)),
        )),
        _ => None,
    }
}

/// The key stores this build carries, each where its crate is more than
/// empty: the platform's default, DPAPI on Windows and the private file on
/// every Unix (`configure::store::PLATFORM_KEY_STORE`), and on macOS
/// the keychain, a node's where its `[store]` names it (ADR-0063 clause 4,
/// amendment 2026-12-06).
pub(crate) fn key_stores() -> Vec<LinkedKeyStore> {
    vec![
        #[cfg(all(feature = "secret", windows))]
        LinkedKeyStore::new("xmip-core-secret-dpapi", |keys| {
            Box::new(secret::Held::new(secret_dpapi::Dpapi::new(keys)))
        }),
        #[cfg(all(feature = "secret", unix))]
        LinkedKeyStore::new("xmip-core-secret-file", |keys| {
            Box::new(secret::Held::new(secret_file::KeyFile::new(keys)))
        }),
        // The keychain keeps its keys as items of one service, not in a
        // directory: `keys` is not its to read.
        #[cfg(all(feature = "secret", target_os = "macos"))]
        LinkedKeyStore::new("xmip-core-secret-keychain", |_| {
            Box::new(secret::Held::new(secret_keychain::Keychain::new("Xmip")))
        }),
    ]
}

/// The archives this build carries: what a Storage node's `[retention]`
/// names (ADR-0040, amendment 2026-12-28).
pub(crate) fn archives() -> Vec<LinkedArchive> {
    vec![
        #[cfg(feature = "archive-file")]
        LinkedArchive::new(configure::retention::DEFAULT_ARCHIVE, |place, _| {
            Box::new(archive_file::FileArchive::new(place))
        }),
    ]
}

/// The first gate's technologies this build carries, in the order the gate
/// asks them: the first claim an arrival carries is the one authenticated
/// (`runtime::arrival`), so a credential the sender presented comes
/// before the peer it connected from, and the certificate a TLS handshake
/// verified before a credential sent inside the connection, and the sender
/// a broker delivered a message as before the peer address.
#[cfg(feature = "identity")]
pub(crate) fn transport_identifiers() -> Vec<Box<dyn TransportIdentifier>> {
    vec![
        #[cfg(feature = "identity-certificate")]
        Box::new(identity_certificate::identify::Certificate),
        #[cfg(feature = "identity-jwt")]
        Box::new(identity_jwt::identify::Jwt::bearer()),
        #[cfg(feature = "identity-api-key")]
        Box::new(identity_api_key::identify::ApiKey::default()),
        #[cfg(feature = "identity-username")]
        Box::new(identity_username::Username::default()),
        Box::new(identity::identify::broker::Broker),
        #[cfg(feature = "identity-ip")]
        Box::new(identity_ip::IpIdentifier::new()),
    ]
}

/// Each transport this build carries, by the feature that links it.
macro_rules! linked {
    ($($feature:literal => $technology:ty),* $(,)?) => {
        vec![$(
            #[cfg(feature = $feature)]
            LinkedTransport::of::<$technology>(),
        )*]
    };
}

/// The transports this build carries, each by its own declaration, in the
/// order of their names: every one written whose far end a node in a
/// process of its own reaches, each proven carrying a file through the
/// service (`.src/test/service/linked.rs`), a serial line's through a
/// pseudo-terminal, which Linux and macOS have, a vendor's presenting
/// the secret its Location names, and `LoRaWAN`'s through a gateway's packet
/// forwarder over UDP (ADR-0015, amendments 2026-11-24, 2026-11-25 and
/// 2026-11-27); and after them those on a link of the kernel's, Bluetooth's
/// among them ([`kernel_transports`]).
pub(crate) fn transports() -> Vec<LinkedTransport> {
    let mut transports: Vec<LinkedTransport> = linked![
        "transport-activemq" => transport_activemq::ActiveMqTransport,
        "transport-amqp" => transport_amqp::AmqpTransport,
        "transport-as2" => transport_as2::As2Transport,
        "transport-as4" => transport_as4::As4Transport,
        "transport-aws-kinesis" => transport_aws_kinesis::KinesisTransport,
        "transport-aws-s3" => transport_aws_s3::S3Transport,
        "transport-aws-sns" => transport_aws_sns::SnsTransport,
        "transport-aws-sqs" => transport_aws_sqs::SqsTransport,
        "transport-azure-blob" => transport_azure_blob::AzureBlobTransport,
        "transport-azure-event-grid" => transport_azure_event_grid::EventGridTransport,
        "transport-azure-event-hubs" => transport_azure_event_hubs::EventHubsTransport,
        "transport-azure-service-bus" => transport_azure_service_bus::ServiceBusTransport,
        "transport-bacnet" => transport_bacnet::BacnetTransport,
        "transport-coap" => transport_coap::CoapTransport,
        "transport-cotp" => transport_cotp::CotpTransport,
        "transport-db2" => transport_db2::Db2Transport,
        "transport-dds" => transport_dds::DdsTransport,
        "transport-dhcp" => transport_dhcp::DhcpTransport,
        "transport-dicom" => transport_dicom::DicomTransport,
        "transport-dnp3" => transport_dnp3::Dnp3Transport,
        "transport-dns" => transport_dns::DnsTransport,
        "transport-ethernet-ip" => transport_ethernet_ip::EtherNetIpTransport,
        "transport-file" => transport_file::FileTransport,
        "transport-ftp" => transport_ftp::FtpTransport,
        "transport-google-cloud-storage" => transport_google_cloud_storage::GcsTransport,
        "transport-google-pub-sub" => transport_google_pub_sub::PubSubTransport,
        "transport-hart" => transport_hart::HartTransport,
        "transport-http" => transport_http::HttpTransport,
        "transport-ibm-mq" => transport_ibm_mq::IbmMqTransport,
        "transport-iec-60870-5-104" => transport_iec_60870_5_104::Iec104Transport,
        "transport-iec-61850" => transport_iec_61850::Iec61850Transport,
        "transport-imap" => transport_imap::ImapTransport,
        "transport-io-link" => transport_io_link::IoLinkTransport,
        "transport-kafka" => transport_kafka::KafkaTransport,
        "transport-knx" => transport_knx::KnxTransport,
        "transport-lorawan" => transport_lorawan::LorawanTransport,
        "transport-m-bus" => transport_m_bus::MBusTransport,
        "transport-mariadb" => transport_mariadb::MariaDbTransport,
        "transport-mdns" => transport_mdns::MdnsTransport,
        "transport-mllp" => transport_mllp::MllpTransport,
        "transport-modbus" => transport_modbus::ModbusTransport,
        "transport-mqtt" => transport_mqtt::MqttTransport,
        "transport-msmq" => transport_msmq::MsmqTransport,
        "transport-mssql" => transport_mssql::MssqlTransport,
        "transport-mysql" => transport_mysql::MySqlTransport,
        "transport-named-pipe" => transport_named_pipe::NamedPipeTransport,
        "transport-nats" => transport_nats::NatsTransport,
        "transport-nats-jetstream" => transport_nats_jetstream::JetStreamTransport,
        "transport-nfs" => transport_nfs::NfsTransport,
        "transport-opc-ua" => transport_opc_ua::OpcUaTransport,
        "transport-oracle" => transport_oracle::OracleTransport,
        "transport-peppol" => transport_peppol::PeppolTransport,
        "transport-pop3" => transport_pop3::Pop3Transport,
        "transport-postgresql" => transport_postgresql::PostgresTransport,
        "transport-rabbitmq" => transport_rabbitmq::RabbitMqTransport,
        "transport-redis-streams" => transport_redis_streams::RedisStreamsTransport,
        "transport-redpanda" => transport_redpanda::RedpandaTransport,
        "transport-s7comm" => transport_s7comm::S7Transport,
        "transport-secs-gem" => transport_secs_gem::SecsGemTransport,
        "transport-serial" => transport_serial::SerialTransport,
        "transport-sftp" => transport_sftp::SftpTransport,
        "transport-smb" => transport_smb::SmbTransport,
        "transport-smtp" => transport_smtp::SmtpTransport,
        "transport-snmp" => transport_snmp::SnmpTransport,
        "transport-sqlite" => transport_sqlite::SqliteTransport,
        "transport-ssdp" => transport_ssdp::SsdpTransport,
        "transport-syslog" => transport_syslog::SyslogTransport,
        "transport-tcp" => transport_tcp::TcpTransport,
        "transport-udp" => transport_udp::UdpTransport,
        "transport-unix-socket" => transport_unix_socket::UnixSocketTransport,
        "transport-webdav" => transport_webdav::WebDavTransport,
        "transport-websocket" => transport_websocket::WebSocketTransport,
        "transport-wireless-m-bus" => transport_wireless_m_bus::WirelessMBusTransport,
    ];
    transports.extend(kernel_transports());
    transports
}

/// The transports that reach a link of the kernel's, in the order of their
/// names: a Bluetooth controller's L2CAP sockets, a CAN interface (can-bus's
/// `socketcan`) and what rides on it, an Ethernet interface's raw socket
/// (ethernet's `packet`) and what rides on it, and an IEEE 802.15.4
/// interface (`net::ieee802154`), which Thread, Zigbee and `WirelessHART`
/// ride, all of which Linux alone has. Each CAN and Ethernet one is proven
/// by a node in a user and network namespace of the test's own, on
/// interfaces it makes there (`.src/test/service/namespaced.rs`; ADR-0015,
/// amendment 2026-11-25), Bluetooth by the node of
/// `.src/test/service/linked.rs`, from the first of two virtual controllers
/// to a far end on the second, and each 802.15.4 one on the machine's own
/// pair of radios, one at a time (`aired.rs`; amendments 2026-11-27).
/// Elsewhere none: a CAN Location there would open a bus inside the node
/// alone, and a Bluetooth or 802.15.4 one reach only a radio in it.
fn kernel_transports() -> Vec<LinkedTransport> {
    cfg_select! {
        target_os = "linux" => linked![
            "transport-bluetooth" => transport_bluetooth::BluetoothTransport,
            "transport-can-bus" => transport_can_bus::CanTransport,
            "transport-canopen" => transport_canopen::CanOpenTransport,
            "transport-ethercat" => transport_ethercat::EtherCatTransport,
            "transport-ethernet" => transport_ethernet::EthernetTransport,
            "transport-iso-tp" => transport_iso_tp::IsoTpTransport,
            "transport-j1939" => transport_j1939::J1939Transport,
            "transport-obd-ii" => transport_obd_ii::ObdTransport,
            "transport-profinet" => transport_profinet::ProfinetTransport,
            "transport-thread" => transport_thread::ThreadTransport,
            "transport-uds" => transport_uds::UdsTransport,
            "transport-wireless-hart" => transport_wireless_hart::WirelessHartTransport,
            "transport-zigbee" => transport_zigbee::ZigbeeTransport,
        ],
        _ => Vec::new(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn each_transport_is_linked_by_the_schemes_a_location_is_entered_with() {
        let linked = Linked {
            transports: transports(),
            ..Linked::default()
        };
        let names: Vec<&str> = linked
            .transports
            .iter()
            .map(LinkedTransport::technology)
            .collect();

        #[cfg(feature = "transport-tcp")]
        assert!(names.contains(&"xmip-core-transport-tcp"), "{names:?}");
        assert!(
            names
                .iter()
                .all(|name| name.starts_with("xmip-core-transport-"))
        );
        assert!(
            linked
                .transports
                .iter()
                .all(|one| !one.schemes().is_empty()),
            "every transport is chosen by a scheme"
        );
        assert_eq!(linked.clashes(), Vec::<String>::new());
    }

    #[cfg(feature = "identity-ip")]
    #[test]
    fn the_first_gate_reads_the_peer_after_every_credential() {
        let mechanisms: Vec<String> = transport_identifiers()
            .iter()
            .map(|identifier| identifier.mechanism().name().to_string())
            .collect();

        assert_eq!(mechanisms.last().map(String::as_str), Some("ip"));
    }

    #[cfg(feature = "identity-location")]
    #[test]
    fn each_location_the_node_starts_admits_what_its_gates_authenticated() {
        // The crate, not this file's `authenticate` module.
        use context::{Alignment, AuthenticatedIdentity, IdentityFacts, Verified};
        use identity::authenticate::{Acceptance, mechanism};
        use identity::authorize::{Action, Attempt};
        use runtime::linked::Started;
        use runtime::receiving::ReceiveGate;

        let gates = [ReceiveGate::new("In", Acceptance::closed())];
        let node = configure::parse_toml(
            "[service]\nname = \"n\"\ncluster_name = \"c\"\nnode_name = \"d\"\n\n\
             [[send_locations]]\nname = \"Out\"\naddress = \"a\"\n",
        )
        .expect("reads");
        let started = Started {
            receive: &gates,
            send: &node.send_locations,
        };
        let policy = location_policies()
            .into_iter()
            .map(|build| build(started))
            .find(|policy| policy.name() == "location")
            .expect("the location policy");
        let facts = IdentityFacts::evaluate(
            Alignment::None,
            AuthenticatedIdentity::new(
                mechanism::mutual_tls(),
                "CN=anyone.example",
                xcore::Established::Passed,
                Verified::Proven,
            ),
            None,
        );

        assert!(
            policy
                .decide(&facts, &Attempt::now(Action::Receive, "In"))
                .is_some_and(|decision| decision.allowed())
        );
        assert_eq!(
            policy.decide(&facts, &Attempt::now(Action::Receive, "Elsewhere")),
            None
        );
        assert!(
            policy
                .decide(&facts, &Attempt::now(Action::Send, "Out"))
                .is_some_and(|decision| decision.allowed()),
            "the owner, 2026-10-19: a Send Location the node starts is admitted"
        );
        assert_eq!(
            policy.decide(&facts, &Attempt::now(Action::Send, "Elsewhere")),
            None
        );
    }

    #[cfg(all(feature = "route-content", feature = "path-edi"))]
    #[test]
    fn a_filter_reads_what_an_edifact_document_says_where_the_build_links_content() {
        let sources = sources();
        let names: Vec<&str> = sources.iter().map(|source| source.technology()).collect();
        assert_eq!(names[0], "content");
        let compiled = |name: &str| {
            let name = expression::Name::parse(name).expect("a name");
            let sources: Vec<&dyn route::Source> = sources.iter().map(AsRef::as_ref).collect();
            route::compile(&name, &sources).is_ok()
        };
        assert!(compiled("message.edi(\"UNH/2/1\")"), "the message type");
        assert!(
            !compiled("message.dot(\"order.id\")"),
            "a language the build left out is refused"
        );
    }

    #[cfg(feature = "resilience")]
    #[test]
    fn a_send_ports_retry_is_the_retry_guard_this_build_links() {
        use resilience::{Attempt, Decision};
        use std::time::Duration;

        let failed = |number| Attempt {
            number,
            elapsed: Duration::ZERO,
            failure: Some(xcore::Failure::retryable("the far end is down")),
        };
        // As the node is handed it (`Linked::retry`): two tries, 5 s apart.
        let built: runtime::linked::RetryGuard = retry;
        let guard = built(2, Duration::from_secs(5));

        assert_eq!(guard.technology(), "retry");
        assert_eq!(
            guard.after(&failed(1)),
            Decision::Wait(Duration::from_secs(5))
        );
        assert_eq!(guard.after(&failed(2)), Decision::Proceed, "its last try");
    }

    #[cfg(feature = "persist-rocksdb")]
    #[test]
    fn the_store_is_linked_where_the_build_carries_its_engine() {
        let engine = engine().map(|engine| engine.technology());
        let stores: Vec<&str> = key_stores()
            .iter()
            .map(LinkedKeyStore::technology)
            .collect();

        assert_eq!(engine, Some(configure::store::ENGINE));
        assert!(
            stores.contains(&configure::store::PLATFORM_KEY_STORE),
            "{stores:?}"
        );
    }
}
