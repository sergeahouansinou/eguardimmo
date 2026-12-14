import type { HelpCenterData } from "@eguardimmo/messagerie";

export const AGENCE_HELP_UPDATED_AT = "2026-11-21";

export const agenceHelpCenter: HelpCenterData = {
  categories: [
    {
      id: "mandats",
      title: "Mandats et mandants",
      articles: [
        {
          id: "mandat-creer",
          question: "Comment créer un nouveau mandat ?",
          answer: "Depuis Mandats, choisissez Nouveau mandat, indiquez le mandant, le type de mandat et les lots, puis les honoraires, le jour de reversement et la durée. Enregistrez un brouillon, ou créez le mandat avec sa date de signature pour l’activer : un mandat activé couvre ses lots et aucun autre mandat de l’agence ne peut les couvrir sur la même période.",
          href: "/mandats/nouveau",
          hrefLabel: "Nouveau mandat",
        },
        {
          id: "mandat-renouveler",
          question: "Comment renouveler un mandat qui expire ?",
          answer: "Les mandats à renouveler sont regroupés dans l’onglet À renouveler de Mandats. Utilisez l’action Renouveler : le mandat est reconduit pour la même durée, aux mêmes conditions, avec une nouvelle échéance. Pour changer les honoraires ou les dates, ajoutez un avenant depuis la fiche du mandat.",
          href: "/mandats",
          hrefLabel: "Ouvrir Mandats",
        },
        {
          id: "devis-refuse",
          question: "Que faire quand un mandant refuse un devis ?",
          answer: "Depuis la fiche de l’intervention, marquez le devis soumis comme refusé : il apparaît alors avec le statut Refusé dans Devis. Vous pouvez ensuite enregistrer un nouveau devis sur la même intervention pour le soumettre au mandant.",
          href: "/devis",
          hrefLabel: "Ouvrir Devis",
        },
      ],
    },
    {
      id: "reversements",
      title: "Reversements et honoraires",
      articles: [
        {
          id: "honoraires-calcul",
          question: "Comment sont calculés mes honoraires ?",
          answer: "Les honoraires se règlent mandat par mandat : taux ou forfait, base de calcul, minimum par lot et par mois, relocation et suivi de travaux sont fixés dans le mandat. Le barème de Honoraires permet de les simuler ; toute modification passe par un avenant signé du mandant.",
          href: "/finances/honoraires/bareme",
          hrefLabel: "Ouvrir le barème",
        },
        {
          id: "reversements-delai",
          question: "Quand les reversements sont-ils effectués ?",
          answer: "Chaque mandat fixe un jour de reversement dans le mois, du 1er au 28. Reversements liste les virements à effectuer pour la période, honoraires déduits ; un loyer impayé n’est pas inclus dans le lot.",
          href: "/finances/reversements",
          hrefLabel: "Ouvrir Reversements",
        },
        {
          id: "impayes-relance",
          question: "Que faire en cas de loyer impayé ?",
          answer: "Les loyers non réglés apparaissent dans Impayés. Ouvrez le dossier pour relancer le locataire et suivre le recouvrement.",
          href: "/finances/impayes",
          hrefLabel: "Ouvrir Impayés",
        },
        {
          id: "reversements-lot",
          question: "Comment préparer un reversement ?",
          answer: "Dans Reversements, ouvrez un mandant ou composez un lot de virements. Les opérations sensibles demandent de confirmer votre identité avec un code de double authentification de moins de 10 minutes.",
          href: "/finances/reversements",
          hrefLabel: "Ouvrir Reversements",
        },
        {
          id: "honoraires",
          question: "Où consulter les honoraires et leur barème ?",
          answer: "Dans Honoraires, vous suivez les honoraires de l’agence ; le barème se simule depuis la page dédiée.",
          href: "/finances/honoraires",
          hrefLabel: "Ouvrir Honoraires",
        },
      ],
    },
    {
      id: "equipe",
      title: "Équipe et sécurité",
      articles: [
        {
          id: "equipe-inviter",
          question: "Comment inviter un collaborateur ?",
          answer: "Dans Équipe, invitez un collaborateur en indiquant son adresse e-mail et son rôle. Les droits de chaque rôle sont consultables dans Rôles et droits.",
          href: "/equipe",
          hrefLabel: "Ouvrir Équipe",
        },
        {
          id: "conformite-pieces",
          question: "Où retrouver mes attestations de conformité ?",
          answer: "Dans Conformité, vous suivez les pièces qui autorisent l’agence à gérer des biens, telles que la carte professionnelle, la garantie financière et l’assurance RCP. Ouvrez une pièce pour la télécharger, la renouveler ou régler ses rappels d’échéance.",
          href: "/conformite",
          hrefLabel: "Ouvrir Conformité",
        },
        {
          id: "journal",
          question: "Où voir ce qui a été fait dans l’agence ?",
          answer: "Le Journal d’activité liste les actions de l’équipe. Il est réservé au titulaire et à l’administrateur.",
          href: "/journal",
          hrefLabel: "Ouvrir le journal",
        },
      ],
    },
    {
      id: "loyers",
      title: "Loyers et impayés",
      articles: [
        {
          id: "loyers-suivi",
          question: "Où suivre les loyers attendus et encaissés ?",
          answer: "Dans Loyers, vous retrouvez les échéances, les paiements enregistrés et les quittances. Un paiement reçu se saisit depuis Encaissements.",
          href: "/finances/loyers",
          hrefLabel: "Ouvrir Loyers",
        },
      ],
    },
    {
      id: "fiscalite",
      title: "Fiscalité et analytique",
      articles: [
        {
          id: "releves-fiscaux",
          question: "Comment préparer les relevés fiscaux de mes mandants ?",
          answer: "Dans Fiscalité des mandants, choisissez l’année de revenus, sélectionnez les mandants puis générez les relevés : la génération se fait par lots de 10 mandants au plus. Un relevé publié devient visible dans l’espace du mandant. Les montants sont à faire valider par un expert-comptable.",
          href: "/finances/fiscalite",
          hrefLabel: "Ouvrir Fiscalité des mandants",
        },
        {
          id: "analytique",
          question: "Que montre l’analytique de l’agence ?",
          answer: "Revenus et dépenses d’après le grand livre, et occupation des lots d’après les baux. La rentabilité par bien et le prévisionnel concernent les bailleurs qui gèrent leur propre patrimoine.",
          href: "/analytique",
          hrefLabel: "Ouvrir Analytique",
        },
      ],
    },
    {
      id: "support",
      title: "Support eGuardImmo",
      articles: [
        {
          id: "support-contact",
          question: "Comment joindre le support ?",
          answer: "Utilisez « Écrire au support » : votre demande est suivie dans Support, où vous lisez les réponses de l’équipe.",
          href: "/support",
          hrefLabel: "Ouvrir Support",
        },
      ],
    },
  ],
  contactTitle: "Contacter le support",
  contact: [],
  emergencyTitle: null,
  emergency: [],
  resources: [{ title: "Calendrier des obligations", detail: "Échéances de conformité", href: "/conformite" }],
};
